import 'package:get/get.dart';
import 'package:serviciosocial/features/edit%20profile/views/agregar_sensor/controllers/descrubir_sensores.dart';

class SensorDiscoveryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => DescrubirSensores());
  }
}
