import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/controllers/auth_controller.dart';
import 'package:serviciosocial/controllers/home_controller.dart';
import 'package:serviciosocial/controllers/theme_controller.dart';
import 'package:serviciosocial/utils/app_textstyles.dart';
import 'package:serviciosocial/view/agregar_sensor.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final homeController = Get.find<HomeController>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    child: const Icon(Icons.person, size: 30),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: GetX<AuthController>(
                      builder: (authController) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello ${authController.userName?.split(' ').first ?? 'User'}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                          const Text(
                            'Good Morning!',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Spacer(),
                  IconButton(
                    onPressed: () {},
                    icon: Icon(Icons.notifications_outlined),
                  ),
                  IconButton(
                    onPressed: () => Get.toNamed('/agregar-sensor'),
                    icon: Icon(Icons.add_outlined),
                  ),
                  GetBuilder<ThemeController>(
                    builder: (controller) => IconButton(
                      onPressed: () => controller.toggleTheme(),
                      icon: Icon(
                        controller.isDarkMode
                            ? Icons.light_mode
                            : Icons.dark_mode,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                if (homeController.cargando.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (homeController.sensores.isEmpty) {
                  return _EmptyState();
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _EstadoGlobal(homeController),
                    const SizedBox(height: 20),
                    _Resumen(homeController),
                    const SizedBox(height: 24),
                    _EventosRecientes(homeController),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  ESTADO GLOBAL
//  Antes usaba s['estado'] == 'alerta' (string de Firestore).
//  Ahora usa s['en_alerta'] (bool) y s['online'] (bool) de RTDB.
// ─────────────────────────────────────────────────────────────
class _EstadoGlobal extends StatelessWidget {
  final HomeController controller;
  const _EstadoGlobal(this.controller);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // ← agregar Obx
      final sensores = controller.sensores;
      final hayAlerta = sensores.any((s) => s['en_alerta'] == true);
      final hayOffline = sensores.any((s) => s['online'] == false);

      final Color color;
      final String texto;

      if (hayAlerta) {
        color = Colors.red;
        texto = "ALERTA ACTIVA";
      } else if (hayOffline) {
        color = Colors.orange;
        texto = "Sensor sin conexión";
      } else {
        color = Colors.green;
        texto = "Todo seguro";
      }

      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(Icons.shield, color: color, size: 30),
            const SizedBox(width: 12),
            Text(texto, style: AppTextStyle.h3.copyWith(color: color)),
          ],
        ),
      );
    });
  }
}

class _Resumen extends StatelessWidget {
  final HomeController controller;
  const _Resumen(this.controller);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // ← agregar Obx
      final sensores = controller.sensores;
      final activos = sensores.where((s) => s['online'] == true).length;
      final alertas = sensores.where((s) => s['en_alerta'] == true).length;

      return Row(
        children: [
          _item("Sensores", sensores.length, Icons.sensors),
          _item("Activos", activos, Icons.wifi, Colors.green),
          _item("Alertas", alertas, Icons.warning, Colors.red),
        ],
      );
    });
  }
}

Widget _item(
  String title,
  int value,
  IconData icon, [
  Color color = Colors.blue,
]) {
  return Expanded(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 6),
          Text("$value", style: AppTextStyle.h3),
          Text(title, style: AppTextStyle.bodySmall),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────
//  EVENTOS RECIENTES
//  Antes casteaba e['timestamp'] como int directamente.
//  Ahora el timestamp viene como String ISO ("2024-06-10T14:30:00")
//  o como int Unix — _parsearTimestamp() maneja ambos casos.
// ─────────────────────────────────────────────────────────────
class _EventosRecientes extends StatelessWidget {
  final HomeController controller;
  const _EventosRecientes(this.controller);

  /// Maneja timestamp como String ISO, int Unix segundos, o null.
  DateTime _parsearTimestamp(dynamic ts) {
    if (ts == null) return DateTime.now();

    // String ISO: "2024-06-10T14:30:00"
    if (ts is String) {
      return DateTime.tryParse(ts) ?? DateTime.now();
    }

    // Int Unix en segundos (como lo guarda el ESP32)
    if (ts is int) {
      return DateTime.fromMillisecondsSinceEpoch(ts * 1000);
    }

    return DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.eventos.isEmpty) {
        return Text("Sin eventos recientes", style: AppTextStyle.bodySmall);
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Eventos recientes", style: AppTextStyle.h3),
          const SizedBox(height: 12),
          ...controller.eventos.map((e) {
            // Todos los eventos de RTDB son sismos confirmados
            final movimiento = e['movimiento'] as double? ?? 0.0;
            final tiempo = _parsearTimestamp(e['timestamp']);
            final esOffline = e['origen'] == 'offline_sync';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.red),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              e['nombre'] ?? "Sensor",
                              style: AppTextStyle.bodyMedium,
                            ),
                            // Indicador visual si el evento llegó desde la cola offline
                            if (esOffline) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  "offline",
                                  style: AppTextStyle.bodySmall.copyWith(
                                    color: Colors.orange,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          "Sismo: ${movimiento.toStringAsFixed(3)} g",
                          style: AppTextStyle.bodySmall.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatoTiempo(tiempo),
                    style: AppTextStyle.bodySmall.copyWith(color: Colors.grey),
                  ),
                ],
              ),
            );
          }),
        ],
      );
    });
  }

  String _formatoTiempo(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60) return "ahora";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m";
    if (diff.inHours < 24) return "${diff.inHours}h";
    return "${t.day}/${t.month}";
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.sensors_off, size: 60),
          const SizedBox(height: 10),
          Text("No hay sensores", style: AppTextStyle.h3),
          const SizedBox(height: 10),
          Text(
            "Agrega tu primer sensor para comenzar",
            style: AppTextStyle.bodySmall,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Get.toNamed('/agregar-sensor'),
            child: Text("Agregar", style: AppTextStyle.buttonMedium),
          ),
        ],
      ),
    );
  }
}
