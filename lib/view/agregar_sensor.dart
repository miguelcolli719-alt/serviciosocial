import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/utils/app_textstyles.dart';

import '../features/edit profile/views/agregar_sensor/controllers/descrubir_sensores.dart';

class AgregarSensor extends GetView<DescrubirSensores> {
  const AgregarSensor({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(
            Icons.arrow_back_ios,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        title: Text(
          'Agregar Sensor',
          style: AppTextStyle.withColor(
            AppTextStyle.h3,
            isDark ? Colors.white : Colors.black,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Conectate al wifi del sensor',
              style: AppTextStyle.withColor(
                AppTextStyle.h3,
                isDark ? Colors.grey[400]! : Colors.grey[600]!,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              'Red wifi: SismoDetector-Config',
              style: AppTextStyle.withColor(
                AppTextStyle.bodyMedium,
                isDark ? Colors.grey[400]! : Colors.grey[600]!,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Contraseña: sismo1234',
              style: AppTextStyle.withColor(
                AppTextStyle.bodySmall,
                isDark ? Colors.grey[400]! : Colors.grey[600]!,
              ),
            ),
            const SizedBox(height: 32),
            Obx(() {
              if (controller.buscandoSensor.value) {
                return _EstadoBuscando(isDark: isDark);
              }

              if (controller.sensorEncontrado.value) {
                return _EstadoEncontrado(
                  sensorID: controller.sensorID.value,
                  sensorNombre: controller.sensorNombre.value,
                  isDark: isDark,
                  onContinuar: controller.continuar,
                );
              }

              if (controller.errorMensaje.value.isNotEmpty) {
                return _EstadoError(
                  mensaje: controller.errorMensaje.value,
                  onReintentar: controller.buscarSensor,
                  isDark: isDark,
                );
              }
              return const SizedBox.shrink();
            }),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _EstadoBuscando extends StatelessWidget {
  final bool isDark;
  const _EstadoBuscando({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 12),
        Text(
          'Buscando sensor...',
          style: AppTextStyle.withColor(
            AppTextStyle.bodyMedium,
            isDark ? Colors.grey[400]! : Colors.grey[600]!,
          ),
        ),
      ],
    );
  }
}

class _EstadoEncontrado extends StatelessWidget {
  final String sensorID;
  final String sensorNombre;
  final bool isDark;
  final VoidCallback onContinuar;

  const _EstadoEncontrado({
    required this.sensorID,
    required this.sensorNombre,
    required this.isDark,
    required this.onContinuar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.green[900] : Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.green[700]! : Colors.green[300]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle,
                color: isDark ? Colors.green[300] : Colors.green[700],
              ),
              const SizedBox(width: 8),
              Text(
                'Sensor encontrado',
                style: AppTextStyle.withColor(
                  AppTextStyle.h3,
                  isDark ? Colors.green[200]! : Colors.green[800]!,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('ID: $sensorID'),
          Text('Nombre: $sensorNombre'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: onContinuar,
              child: const Text('Continuar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstadoError extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;
  final bool isDark;

  const _EstadoError({
    required this.mensaje,
    required this.onReintentar,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.red[900] : Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.red[700]! : Colors.red[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.wifi_off,
                color: isDark ? Colors.red[300] : Colors.red[700],
              ),
              const SizedBox(width: 8),
              Text(
                'Sin conexion',
                style: AppTextStyle.withColor(
                  AppTextStyle.h3,
                  isDark ? Colors.red[200]! : Colors.red[800]!,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            mensaje,
            style: AppTextStyle.withColor(
              AppTextStyle.bodySmall,
              isDark ? Colors.red[200]! : Colors.red[700]!,
            ),
          ),

          const SizedBox(height: 12),

          TextButton.icon(
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
