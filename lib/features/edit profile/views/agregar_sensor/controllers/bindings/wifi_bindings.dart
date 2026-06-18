import 'package:get/get.dart';
import 'package:serviciosocial/features/edit%20profile/views/agregar_sensor/controllers/wifi_controller.dart';

class WifiBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => WifiController());
  }
}
