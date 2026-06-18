import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/controllers/auth_controller.dart';

// ─────────────────────────────────────────────────────────────
// Handler para mensajes en background
// ─────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();

  debugPrint('[FCM Background] ${message.notification?.title}');
}

class NotificationController extends GetxController {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  @override
  void onInit() {
    super.onInit();
    _inicializar();
  }

  // ─────────────────────────────────────────────────────────────
  // Inicialización principal
  // ─────────────────────────────────────────────────────────────
  Future<void> _inicializar() async {
    try {
      // ── Pedir permisos ─────────────────────────────
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('[FCM] Permisos denegados.');
        return;
      }

      debugPrint('[FCM] Permisos: ${settings.authorizationStatus}');

      // ── Intentar guardar token ─────────────────────
      await sincronizarToken();

      // ── Escuchar renovación de token ───────────────
      _messaging.onTokenRefresh.listen(_guardarTokenEnRTDB);

      // ── Mensajes foreground ────────────────────────
      FirebaseMessaging.onMessage.listen(_manejarMensajeForeground);

      // ── App abierta desde notificación ─────────────
      FirebaseMessaging.onMessageOpenedApp.listen(_manejarTapNotificacion);

      // ── App cerrada → abierta desde notificación ──
      final inicial = await _messaging.getInitialMessage();

      if (inicial != null) {
        _manejarTapNotificacion(inicial);
      }
    } catch (e) {
      debugPrint('[FCM] Error inicializando: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Método público para sincronizar token
  // Llamar después del login
  // ─────────────────────────────────────────────────────────────
  Future<void> sincronizarToken() async {
    await _guardarToken();
  }

  Future<String?> _esperarUid() async {
    for (int i = 0; i < 10; i++) {
      final uid = Get.find<AuthController>().user?.uid;

      if (uid != null) {
        return uid;
      }

      await Future.delayed(const Duration(milliseconds: 500));
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────
  // Obtener token y guardarlo
  // ─────────────────────────────────────────────────────────────
  Future<void> _guardarToken() async {
    try {
      final token = await _messaging.getToken();

      if (token == null) {
        debugPrint('[FCM] Token null.');
        return;
      }

      final uid = await _esperarUid();

      if (uid == null) {
        debugPrint('[FCM] UID no disponible.');
        return;
      }

      debugPrint('[FCM] Token: $token');

      await FirebaseDatabase.instance.ref('usuarios/$uid/fcm_token').set(token);

      debugPrint('[FCM] ✓ Token guardado en RTDB.');
    } catch (e) {
      debugPrint('[FCM] Error guardando token: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Guardar token en RTDB
  // ─────────────────────────────────────────────────────────────
  Future<void> _guardarTokenEnRTDB(String token) async {
    try {
      final uid = await _esperarUid();

      if (uid == null) return;

      await FirebaseDatabase.instance.ref('usuarios/$uid/fcm_token').set(token);

      debugPrint('[FCM] ✓ Token actualizado.');
    } catch (e) {
      debugPrint('[FCM] Error actualizando token: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Foreground
  // ─────────────────────────────────────────────────────────────
  void _manejarMensajeForeground(RemoteMessage message) {
    debugPrint('[FCM Foreground] ${message.notification?.title}');

    if (Get.isDialogOpen ?? false) return;

    final titulo = message.notification?.title ?? '¡Sismo detectado!';

    final cuerpo = message.notification?.body ?? '';

    final data = message.data;

    Get.dialog(
      AlertDialog(
        backgroundColor: Get.theme.scaffoldBackgroundColor,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        contentPadding: const EdgeInsets.all(24),

        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),

              child: const Icon(
                Icons.crisis_alert,
                color: Colors.red,
                size: 40,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              titulo,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            Text(
              cuerpo,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: () {
                  Get.back();

                  if (data['deviceId'] != null) {
                    _navegarADetalles(data);
                  }
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),

                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),

                child: const Text(
                  'Ver detalles',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),

            const SizedBox(height: 8),

            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      ),

      barrierDismissible: false,
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Tap en notificación
  // ─────────────────────────────────────────────────────────────
  void _manejarTapNotificacion(RemoteMessage message) {
    final data = message.data;

    debugPrint('[FCM Tap] data: $data');

    if (data['deviceId'] != null) {
      _navegarADetalles(data);
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Navegación
  // ─────────────────────────────────────────────────────────────
  void _navegarADetalles(Map<String, dynamic> data) {
    try {
      final homeController = Get.find();

      final sensores = homeController.sensores as List;

      final sensor = sensores.firstWhere(
        (s) => s['id'] == data['deviceId'],

        orElse: () => {
          'id': data['deviceId'],
          'nombre': 'Sensor',
          'online': false,
        },
      );

      Get.toNamed('/sensor-detalles', arguments: sensor);
    } catch (e) {
      debugPrint('[FCM] No se pudo navegar: $e');
    }
  }
}
