import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/controllers/auth_controller.dart';
import 'package:serviciosocial/utils/app_textstyles.dart';

class DetallesSensorScreen extends StatelessWidget {
  const DetallesSensorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    if (args == null || args is! Map<String, dynamic>) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalles')),
        body: const Center(child: Text('No se recibió información del sensor')),
      );
    }

    final sensor = args;
    final uid = Get.find<AuthController>().user?.uid ?? '';
    final deviceId = sensor['id'] as String;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          sensor['nombre'] ?? 'Sensor',
          style: AppTextStyle.withColor(
            AppTextStyle.h3,
            isDark ? Colors.white : Colors.black,
          ),
        ),
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance
            .ref('usuarios/$uid/dispositivos/$deviceId')
            .onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data?.snapshot.value;
          final dispositivo = data != null
              ? Map<String, dynamic>.from(data as Map)
              : <String, dynamic>{};

          final estado = dispositivo.containsKey('estado')
              ? Map<String, dynamic>.from(dispositivo['estado'] as Map)
              : <String, dynamic>{};

          final info = dispositivo.containsKey('info')
              ? Map<String, dynamic>.from(dispositivo['info'] as Map)
              : <String, dynamic>{};

          // ── Último sismo ──────────────────────────
          Map<String, dynamic>? ultimoSismo;
          if (dispositivo.containsKey('sismos')) {
            final sismosMap = Map<String, dynamic>.from(
              dispositivo['sismos'] as Map,
            );
            if (sismosMap.isNotEmpty) {
              final sorted = sismosMap.entries.toList()
                ..sort((a, b) => b.key.compareTo(a.key));
              ultimoSismo = Map<String, dynamic>.from(
                sorted.first.value as Map,
              );
            }
          }

          // ── Online real ───────────────────────────
          final ultimoReporte = estado['ultimo_reporte'];
          bool onlineReal = false;
          if (ultimoReporte is int && ultimoReporte > 0) {
            final ultimaVez = DateTime.fromMillisecondsSinceEpoch(
              ultimoReporte * 1000,
            );
            onlineReal = DateTime.now().difference(ultimaVez).inSeconds < 60;
          }

          final enAlerta = estado['en_alerta'] as bool? ?? false;
          final magnitud = (estado['magnitud_actual'] ?? 0).toDouble();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // ── Online/Offline ────────────────────
              _EstadoCard(onlineReal: onlineReal, isDark: isDark),
              const SizedBox(height: 16),

              // ── Alerta o normal ───────────────────
              _AlertaCard(enAlerta: enAlerta, isDark: isDark),
              const SizedBox(height: 16),

              // ── Magnitud actual ───────────────────
              _MagnitudCard(magnitud: magnitud, isDark: isDark),
              const SizedBox(height: 16),

              // ── Último sismo ──────────────────────
              _UltimoSismoCard(sismo: ultimoSismo, isDark: isDark),
              const SizedBox(height: 16),

              // ── Info dispositivo ──────────────────
              _InfoCard(info: info, sensor: sensor, isDark: isDark),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  ONLINE / OFFLINE
// ─────────────────────────────────────────────────────────────
class _EstadoCard extends StatelessWidget {
  final bool onlineReal;
  final bool isDark;

  const _EstadoCard({required this.onlineReal, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final color = onlineReal ? Colors.green : Colors.grey;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              onlineReal ? Icons.wifi : Icons.wifi_off,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Conexión',
                style: AppTextStyle.bodySmall.copyWith(color: Colors.grey),
              ),
              Text(
                onlineReal ? 'En línea' : 'Sin conexión',
                style: AppTextStyle.h3.copyWith(color: color),
              ),
            ],
          ),
          const Spacer(),
          _PuntoAnimado(color: color, activo: onlineReal),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  ALERTA O NORMAL
// ─────────────────────────────────────────────────────────────
class _AlertaCard extends StatelessWidget {
  final bool enAlerta;
  final bool isDark;

  const _AlertaCard({required this.enAlerta, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final color = enAlerta ? Colors.red : const Color(0xFF0066FF);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              enAlerta ? Icons.warning_rounded : Icons.shield_outlined,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estado sísmico',
                style: AppTextStyle.bodySmall.copyWith(color: Colors.grey),
              ),
              Text(
                enAlerta ? 'Alerta activa' : 'Normal',
                style: AppTextStyle.h3.copyWith(color: color),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  MAGNITUD ACTUAL
// ─────────────────────────────────────────────────────────────
class _MagnitudCard extends StatelessWidget {
  final double magnitud;
  final bool isDark;

  const _MagnitudCard({required this.magnitud, required this.isDark});

  Color _colorMagnitud() {
    if (magnitud >= 1.5) return Colors.red;
    if (magnitud >= 1.3) return Colors.orange;
    if (magnitud > 1.0) return Colors.amber[700]!;
    return Colors.grey;
  }

  String _nivelMagnitud() {
    if (magnitud >= 1.5) return 'Fuerte';
    if (magnitud >= 1.3) return 'Moderado';
    if (magnitud > 1.0) return 'Leve';
    return 'Sin actividad';
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorMagnitud();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.sensors, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Magnitud actual',
                style: AppTextStyle.bodySmall.copyWith(color: Colors.grey),
              ),
              Text(
                '${magnitud.toStringAsFixed(3)} g',
                style: AppTextStyle.h3.copyWith(color: color),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _nivelMagnitud(),
              style: AppTextStyle.bodySmall.copyWith(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  ÚLTIMO SISMO
// ─────────────────────────────────────────────────────────────
class _UltimoSismoCard extends StatelessWidget {
  final Map<String, dynamic>? sismo;
  final bool isDark;

  const _UltimoSismoCard({required this.sismo, required this.isDark});

  String _formatoFecha(dynamic ts) {
    if (ts == null || ts == 0) return 'Sin fecha';
    final t = DateTime.fromMillisecondsSinceEpoch((ts as int) * 1000);
    return '${t.day.toString().padLeft(2, '0')}/'
        '${t.month.toString().padLeft(2, '0')}/'
        '${t.year}  '
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}:'
        '${t.second.toString().padLeft(2, '0')}';
  }

  Color _colorMagnitud(double mag) {
    if (mag >= 1.5) return Colors.red;
    if (mag >= 1.3) return Colors.orange;
    return Colors.amber[700]!;
  }

  String _nivelMagnitud(double mag) {
    if (mag >= 1.5) return 'Fuerte';
    if (mag >= 1.3) return 'Moderado';
    return 'Leve';
  }

  @override
  Widget build(BuildContext context) {
    final grayColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    if (sismo == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.withOpacity(0.15)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.crisis_alert,
                color: Colors.grey[400],
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Último sismo',
                  style: AppTextStyle.bodySmall.copyWith(color: Colors.grey),
                ),
                Text(
                  'Sin registros',
                  style: AppTextStyle.h3.copyWith(color: grayColor),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final mag = (sismo!['magnitud_g'] ?? 0).toDouble();
    final color = _colorMagnitud(mag);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.crisis_alert, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Último sismo',
                  style: AppTextStyle.bodySmall.copyWith(color: Colors.grey),
                ),
                Text(
                  '${mag.toStringAsFixed(3)} g  •  ${_nivelMagnitud(mag)}',
                  style: AppTextStyle.h3.copyWith(color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatoFecha(sismo!['timestamp']),
                  style: AppTextStyle.bodySmall.copyWith(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  INFO DISPOSITIVO
// ─────────────────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final Map<String, dynamic> info;
  final Map<String, dynamic> sensor;
  final bool isDark;

  const _InfoCard({
    required this.info,
    required this.sensor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final color = const Color(0xFF0066FF);
    final grayColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.memory, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Text(
                'Dispositivo',
                style: AppTextStyle.h3.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _InfoRow(
            icono: Icons.location_on_outlined,
            label: 'Ubicación',
            valor: sensor['ubicacion'] ?? 'Sin ubicación',
            color: grayColor,
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icono: Icons.system_update_outlined,
            label: 'Firmware',
            valor: info['firmware'] ?? 'Sin datos',
            color: grayColor,
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icono: Icons.router_outlined,
            label: 'IP local',
            valor: info['ip'] ?? 'Sin datos',
            color: grayColor,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icono;
  final String label;
  final String valor;
  final Color color;

  const _InfoRow({
    required this.icono,
    required this.label,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: AppTextStyle.bodySmall.copyWith(color: color, fontSize: 13),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            valor,
            style: AppTextStyle.bodySmall.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  PUNTO ANIMADO
// ─────────────────────────────────────────────────────────────
class _PuntoAnimado extends StatefulWidget {
  final Color color;
  final bool activo;

  const _PuntoAnimado({required this.color, required this.activo});

  @override
  State<_PuntoAnimado> createState() => _PuntoAnimadoState();
}

class _PuntoAnimadoState extends State<_PuntoAnimado>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.4, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.activo) {
      return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      );
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: widget.color.withOpacity(_animation.value),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
