import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/controllers/auth_controller.dart';

class HomeController extends GetxController {
  final sensores = <Map<String, dynamic>>[].obs;
  final eventos = <Map<String, dynamic>>[].obs;
  final cargando = true.obs;

  final auth = Get.find<AuthController>();
  final List<StreamSubscription> _subs = [];
  Timer? _timerPresencia;

  @override
  void onInit() {
    super.onInit();
    escucharSensores();
    escucharEventos();

    // Verificar presencia cada 10s — más rápido que el heartbeat de 30s
    // así detectamos offline en máximo 10s después del timeout
    _timerPresencia = Timer.periodic(const Duration(seconds: 10), (_) {
      _recalcularPresencia();
    });
  }

  void cancelarStreams() {
    _timerPresencia?.cancel();
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
  }

  @override
  void onClose() {
    _timerPresencia?.cancel();
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
    cancelarStreams();
    super.onClose();
  }

  // ── Calcular si un sensor está online ──────────────────
  // El ESP32 hace heartbeat cada 30s (INTERVALO_HEARTBEAT_MS)
  // Si hace más de 60s que no reporta → offline
  bool _estaOnline(dynamic ultimoReporte) {
    if (ultimoReporte == null) return false;
    if (ultimoReporte is! int || ultimoReporte <= 0) return false;

    final ultimaVez = DateTime.fromMillisecondsSinceEpoch(ultimoReporte * 1000);
    return DateTime.now().difference(ultimaVez).inSeconds < 20;
  }

  void escucharSensores() {
    final uid = auth.user?.uid;
    if (uid == null) return;

    final ref = FirebaseDatabase.instance.ref('usuarios/$uid/dispositivos');

    final sub = ref.onValue.listen((event) {
      final data = event.snapshot.value;

      if (data == null) {
        sensores.value = [];
        cargando.value = false;
        return;
      }

      final dispositivosMap = Map<String, dynamic>.from(data as Map);
      final lista = <Map<String, dynamic>>[];

      dispositivosMap.forEach((deviceId, deviceData) {
        final device = Map<String, dynamic>.from(deviceData as Map);

        final info = device.containsKey('info')
            ? Map<String, dynamic>.from(device['info'] as Map)
            : <String, dynamic>{};

        final estado = device.containsKey('estado')
            ? Map<String, dynamic>.from(device['estado'] as Map)
            : <String, dynamic>{};

        final ultimoReporte = estado['ultimo_reporte'];

        // Online real basado en ultimo_reporte
        final onlineReal = _estaOnline(ultimoReporte);

        print(
          '[Presencia] $deviceId | ultimo_reporte: $ultimoReporte | online: $onlineReal',
        );

        lista.add({
          'id': deviceId,
          'nombre': info['nombre'] ?? deviceId,
          'ubicacion': info['ubicacion'] ?? 'Sin ubicación',
          'ip': info['ip'] ?? '',
          'firmware': info['firmware'] ?? '',
          'rssi': estado['wifi_rssi'] ?? 0,
          'online': onlineReal,
          'en_alerta': estado['en_alerta'] ?? false,
          'magnitud': (estado['magnitud_actual'] ?? 0).toDouble(),
          'timestamp': ultimoReporte ?? 0,
          'heap_libre': estado['heap_libre'] ?? 0,
        });
      });

      sensores.value = lista;
      cargando.value = false;
    });

    _subs.add(sub);
  }

  // ── Timer: recalcula online/offline cada 10s ───────────
  // Necesario porque Firebase no manda update cuando
  // el ESP32 se apaga — solo cuando escribe algo nuevo.
  void _recalcularPresencia() {
    if (sensores.isEmpty) return;

    bool huboCambio = false;

    final actualizados = sensores.map((s) {
      final onlineAntes = s['online'] as bool? ?? false;
      final onlineAhora = _estaOnline(s['timestamp']);

      if (onlineAntes != onlineAhora) {
        huboCambio = true;
        print(
          '[Presencia] ${s['nombre']} cambió a ${onlineAhora ? 'ONLINE' : 'OFFLINE'}',
        );
      }

      return {...s, 'online': onlineAhora};
    }).toList();

    if (huboCambio) {
      sensores.assignAll(actualizados); // ← assignAll fuerza el rebuild
    }
  }

  void escucharEventos() {
    final uid = auth.user?.uid;
    if (uid == null) return;

    final refDispositivos = FirebaseDatabase.instance.ref(
      'usuarios/$uid/dispositivos',
    );

    final sub = refDispositivos.onValue.listen((event) {
      final data = event.snapshot.value;
      if (data == null) return;

      final dispositivosMap = Map<String, dynamic>.from(data as Map);
      final eventosTemp = <Map<String, dynamic>>[];

      dispositivosMap.forEach((deviceId, _) {
        final refSismos = FirebaseDatabase.instance
            .ref('usuarios/$uid/dispositivos/$deviceId/sismos')
            .limitToLast(10);

        final subSismos = refSismos.onValue.listen((sismoEvent) {
          final sismosData = sismoEvent.snapshot.value;
          if (sismosData == null) return;

          final sismosMap = Map<String, dynamic>.from(sismosData as Map);

          sismosMap.forEach((tsKey, sismoData) {
            final sismo = Map<String, dynamic>.from(sismoData as Map);
            final yaExiste = eventosTemp.any((e) => e['id'] == tsKey);
            if (!yaExiste) {
              eventosTemp.add({
                'id': tsKey,
                'nombre': sismo['device_name'] ?? deviceId,
                'device_id': sismo['device_id'] ?? deviceId,
                'movimiento': (sismo['magnitud_g'] ?? 0).toDouble(),
                'timestamp': sismo['timestamp'] ?? 0,
                'confirmado': sismo['confirmado'] ?? false,
                'origen': sismo['origen'] ?? 'directo',
              });
            }
          });

          eventosTemp.sort((a, b) => b['id'].compareTo(a['id']));
          eventos.assignAll(eventosTemp);
        });

        _subs.add(subSismos);
      });
    });

    _subs.add(sub);
  }

  bool get hayAlertaActiva => sensores.any((s) => s['en_alerta'] == true);
}
