import 'package:get/get.dart';
import 'package:serviciosocial/features/edit%20profile/views/agregar_sensor/controllers/sensor_name_controller.dart';

class SensorNameBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => SensorNameController());
  }
}
