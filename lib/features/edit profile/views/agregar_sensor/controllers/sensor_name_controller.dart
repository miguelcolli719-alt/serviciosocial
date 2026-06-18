import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SensorNameController extends GetxController {
  final nombreController = TextEditingController();
  final ubicacionController = TextEditingController();
  final guardando = false.obs;
  final sensorID = ''.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args != null) {
      sensorID.value = args['sensorID'] ?? '';
    }
  }

  void guardar() {
    final nombre = nombreController.text.trim();
    final ubicacion = ubicacionController.text.trim();

    if (nombre.isEmpty) {
      Get.snackbar(
        'Error',
        'Ingresa un nombre para el sensor',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    if (ubicacion.isEmpty) {
      Get.snackbar(
        'Error',
        'Ingresa la ubicacion',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    Get.toNamed(
      '/sensor-wifi',
      arguments: {
        'sensorID': sensorID.value,
        'nombre': nombre,
        'ubicacion': ubicacion,
      },
    );
  }
}
