import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class DescrubirSensores extends GetxController {
  static const String _ipEsp32 = 'http://192.168.4.1';

  final buscandoSensor = false.obs;
  final sensorEncontrado = false.obs;
  final errorMensaje = ''.obs;

  final sensorID = ''.obs;
  final sensorNombre = ''.obs;

  @override
  void onInit() {
    super.onInit();
    buscarSensor();
  }

  Future<void> buscarSensor() async {
    buscandoSensor.value = true;
    sensorEncontrado.value = false;
    errorMensaje.value = '';

    try {
      final respuesta = await http
          .get(Uri.parse('$_ipEsp32/status'))
          .timeout(const Duration(seconds: 5));

      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);

        final conectado = datos['wifiConected'] ?? false;
        if (conectado == false) {
          // ✅ Sensor NUEVO → mostrar
          sensorID.value = datos['sensorID'] ?? 'Sin ID';
          sensorNombre.value = datos['nombre'] ?? 'Nuevo sensor';
          sensorEncontrado.value = true;
        } else {
          errorMensaje.value =
              'Este sensor ya está configurado y conectado a una red.';
        }
      } else {
        errorMensaje.value =
            'El sensor respondio con un error. Intenta de nuevo.';
      }
    } catch (e) {
      errorMensaje.value =
          'No se encontro ningun sensor.\n¿Ya se conecto al WiFi SismoDetector-Config?';
    } finally {
      buscandoSensor.value = false;
    }
  }

  void continuar() {
    Get.toNamed('/sensor-nombre', arguments: {'sensorID': sensorID.value});
  }
}
