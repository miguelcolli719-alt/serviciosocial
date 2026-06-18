import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:serviciosocial/controllers/auth_controller.dart';
import 'package:serviciosocial/config/firebase_config.dart';
import 'package:serviciosocial/utils/app_textstyles.dart';

class WifiController extends GetxController {
  static const String baseUrl = 'http://192.168.4.1';

  var loading = false.obs;
  var redes = <Map<String, dynamic>>[].obs;
  var error = ''.obs;
  var conectando = false.obs;

  @override
  void onInit() {
    super.onInit();
    escanearWifi();
  }

  Future<void> escanearWifi() async {
    try {
      loading.value = true;
      error.value = '';

      final res = await http
          .get(Uri.parse('$baseUrl/scan'))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        redes.value = List<Map<String, dynamic>>.from(data['redes']);
      } else {
        error.value = 'Error al escanear (código ${res.statusCode})';
      }
    } catch (e) {
      error.value =
          'No se pudo conectar al sensor (¿estás en la red SismoDetector?)';
    } finally {
      loading.value = false;
    }
  }

  void seleccionarRed(BuildContext context, String ssid, bool esSegura) {
    if (!esSegura) {
      conectarWifi(ssid, '');
      return;
    }

    final passwordController = TextEditingController();
    final obscure = true.obs;

    Get.bottomSheet(
      AnimatedPadding(
        padding: MediaQuery.of(context).viewInsets,
        duration: const Duration(milliseconds: 100),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            children: [
              Text(
                'Conectar a $ssid',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => TextField(
                  controller: passwordController,
                  autofocus: true,
                  obscureText: obscure.value,
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure.value ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () => obscure.value = !obscure.value,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final password = passwordController.text.trim();
                    if (password.isEmpty) {
                      Get.snackbar('Error', 'Ingresa la contraseña');
                      return;
                    }
                    Get.back();
                    conectarWifi(ssid, password);
                  },
                  child: Text(
                    'Conectar',
                    style: AppTextStyle.withColor(
                      AppTextStyle.buttonSmall,
                      Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> conectarWifi(String ssid, String password) async {
    try {
      conectando.value = true;

      final authController = Get.find<AuthController>();
      final uid = authController.user?.uid ?? '';
      final email = authController.user?.email ?? '';
      final fbPassword = authController.userPassword ?? '';

      // Verificar sesión completa
      if (uid.isEmpty || email.isEmpty || fbPassword.isEmpty) {
        Get.snackbar(
          'Sesión incompleta',
          'Cierra sesión y vuelve a iniciarla para configurar un sensor.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 4),
        );
        // Si no hay password en memoria, mandar al login
        if (fbPassword.isEmpty) {
          Get.offAllNamed('/login');
        }
        return;
      }

      final args = Get.arguments as Map<String, dynamic>;
      final sensorID = args['sensorID'] as String;
      final nombre = args['nombre'] as String;
      final ubicacion = args['ubicacion'] as String;

      // ── 1. POST /config al ESP32 ─────────────────────────
      try {
        await http
            .post(
              Uri.parse('$baseUrl/config'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'ssid': ssid,
                'password': password,
                'fb_url': FirebaseConfig.databaseUrl, // fijo para todos
                'fb_key': FirebaseConfig.apiKey, // fijo para todos
                'fb_email': email, // ← del usuario logueado
                'fb_password': fbPassword, // ← del usuario logueado
                'uid': uid,
                'device_id': sensorID,
                'device_name': nombre,
              }),
            )
            .timeout(const Duration(seconds: 5));
      } on Exception {
        // ESP32 reinicia al guardar → corta la conexión, es normal
      }

      // ── 2. Esperar reconexión a internet ─────────────────
      Get.snackbar(
        'Configurando sensor...',
        'Espera mientras el sensor se conecta a $ssid',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 8),
      );
      await Future.delayed(const Duration(seconds: 8));

      // ── 3. Escribir /info en Firebase ────────────────────
      await FirebaseDatabase.instance
          .ref('usuarios/$uid/dispositivos/$sensorID/info')
          .update({
            'device_id': sensorID,
            'nombre': nombre,
            'ubicacion': ubicacion,
            'uid_propietario': uid,
            'configurado_en': ServerValue.timestamp,
          });

      // ── 4. Estado inicial ─────────────────────────────────
      await FirebaseDatabase.instance
          .ref('usuarios/$uid/dispositivos/$sensorID/estado')
          .update({
            'online': false,
            'en_alerta': false,
            'magnitud_actual': 0.0,
            'ultimo_reporte': 0,
          });

      Get.snackbar(
        'Éxito',
        'Sensor "$nombre" configurado correctamente',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      Get.offAllNamed('/main');
    } catch (e) {
      debugPrint('[WiFi] Error inesperado: $e');
      Get.snackbar(
        'Error',
        'No se pudo guardar el sensor. Intenta de nuevo.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      conectando.value = false;
    }
  }
}
