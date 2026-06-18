import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/controllers/auth_controller.dart';
import 'package:serviciosocial/controllers/home_controller.dart';
import 'package:serviciosocial/utils/app_textstyles.dart';
import 'package:serviciosocial/view/detalles_screen.dart';

class MissensoresScreen extends StatelessWidget {
  const MissensoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final homeController = Get.find<HomeController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Mis sensores',
          style: AppTextStyle.withColor(
            AppTextStyle.h3,
            isDark ? Colors.white : Colors.black,
          ),
        ),
      ),
      body: Obx(() {
        if (homeController.cargando.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (homeController.sensores.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.sensors_off, size: 60, color: Colors.grey[400]),
                const SizedBox(height: 12),
                Text('No tienes sensores', style: AppTextStyle.h3),
                const SizedBox(height: 8),
                Text(
                  'Agrega tu primer sensor para comenzar',
                  style: AppTextStyle.bodySmall,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Get.toNamed('/agregar-sensor'),
                  child: Text('Agregar', style: AppTextStyle.buttonMedium),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: homeController.sensores.length,
          itemBuilder: (context, index) {
            final sensor = homeController.sensores[index];
            return GestureDetector(
              onTap: () {
                Get.to(() => const DetallesSensorScreen(), arguments: sensor);
              },
              child: _SensorCard(sensor: sensor),
            );
          },
        );
      }),
    );
  }
}

class _SensorCard extends StatelessWidget {
  final Map<String, dynamic> sensor;
  const _SensorCard({required this.sensor});

  // ── Usa sensor['online'] que ya calcula HomeController ──
  bool get _estaActivo => sensor['online'] as bool? ?? false;

  // ── Usa sensor['en_alerta'] (bool) del ESP32 ───────────
  bool get _enAlerta => sensor['en_alerta'] as bool? ?? false;

  String _formatoTimestamp() {
    final timestamp = sensor['timestamp'];
    if (timestamp == null || timestamp == 0) return 'Sin datos';
    final ts = timestamp is int
        ? timestamp
        : int.tryParse(timestamp.toString()) ?? 0;
    if (ts == 0) return 'Sin datos';
    final tiempo = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
    final diff = DateTime.now().difference(tiempo);
    if (diff.inSeconds < 60) return 'ahora';
    if (diff.inMinutes < 60) return 'hace ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'hace ${diff.inHours}h';
    return '${tiempo.day}/${tiempo.month}/${tiempo.year}';
  }

  Color _colorEstado() {
    if (_enAlerta) return Colors.red;
    if (_estaActivo) return Colors.green;
    return Colors.grey;
  }

  IconData _iconEstado() {
    if (_enAlerta) return Icons.warning_rounded;
    if (_estaActivo) return Icons.check_circle_rounded;
    return Icons.sensors_off;
  }

  String _textoEstado() {
    if (_enAlerta) return 'Alerta sísmica';
    if (_estaActivo) return 'Normal';
    return 'Sin conexión';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorEstado = _colorEstado();
    final grayColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;
    final activo = _estaActivo;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.2)
                : Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.sensors, color: colorEstado, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  sensor['nombre'] ?? 'Sensor',
                  style: AppTextStyle.h3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(_iconEstado(), color: colorEstado, size: 16),
              const SizedBox(width: 6),
              Text(
                _textoEstado(),
                style: AppTextStyle.bodySmall.copyWith(color: colorEstado),
              ),
              const Spacer(),
              // ── Indicador online/offline ────────────────
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: activo
                      ? Colors.green.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: activo ? Colors.green : Colors.grey,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      activo ? 'Activo' : 'Inactivo',
                      style: AppTextStyle.bodySmall.copyWith(
                        color: activo ? Colors.green : Colors.grey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 14, color: grayColor),
              const SizedBox(width: 4),
              Text(
                sensor['ubicacion'] ?? 'Sin ubicación',
                style: AppTextStyle.bodySmall.copyWith(color: grayColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.access_time, size: 14, color: grayColor),
              const SizedBox(width: 4),
              Text(
                'Última actualización: ${_formatoTimestamp()}',
                style: AppTextStyle.bodySmall.copyWith(
                  color: grayColor,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
