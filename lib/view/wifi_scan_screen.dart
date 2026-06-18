import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/features/edit%20profile/views/agregar_sensor/controllers/wifi_controller.dart';
import 'package:serviciosocial/utils/app_textstyles.dart';

class WifiScanScreen extends GetView<WifiController> {
  const WifiScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Selecciona tu WiFi',
          style: AppTextStyle.withColor(
            AppTextStyle.h3,
            isDark ? Colors.white : Colors.black,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.loading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.error.value.isNotEmpty) {
          return _ErrorView(
            mensaje: controller.error.value,
            onRetry: controller.escanearWifi,
          );
        }

        return RefreshIndicator(
          onRefresh: controller.escanearWifi,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.redes.length,
            itemBuilder: (context, index) {
              final red = controller.redes[index];
              return _WifiItem(
                ssid: red['ssid'],
                rssi: red['rssi'],
                esSegura: red['segura'] ?? true,
                onTap: () => controller.seleccionarRed(
                  context,
                  red['ssid'],
                  red['segura'] ?? true,
                ),
              );
            },
          ),
        );
      }),
    );
  }
}

class _WifiItem extends StatelessWidget {
  final String ssid;
  final int rssi;
  final bool esSegura;
  final VoidCallback onTap;

  const _WifiItem({
    required this.ssid,
    required this.rssi,
    required this.esSegura,
    required this.onTap,
  });

  IconData getIcon() {
    if (rssi > -50) return Icons.wifi;
    if (rssi > -70) return Icons.wifi_2_bar;
    return Icons.wifi_1_bar;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: Icon(getIcon(), color: Theme.of(context).primaryColor),
        title: Text(
          ssid,
          style: AppTextStyle.withColor(
            AppTextStyle.bodyMedium,
            isDark ? Colors.white : Colors.black,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String mensaje;
  final VoidCallback onRetry;

  const _ErrorView({required this.mensaje, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off, size: 50),
          const SizedBox(height: 10),
          Text(mensaje),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
