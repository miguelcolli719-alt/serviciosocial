import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class SensorStatusController extends GetxController {
  var estados = <String, bool>{}.obs;

  void iniciarMonitoreo(List<Map<String, dynamic>> sensores) {
    everAll([sensores.obs], (_) {});

    Future.doWhile(() async {
      for (var sensor in sensores) {
        final id = sensor['id'];
        final ip = sensor['ip'];

        if (ip != null && ip != '') {
          try {
            final res = await http
                .get(Uri.parse('http://$ip/status'))
                .timeout(const Duration(seconds: 2));

            estados[id] = res.statusCode == 200;
          } catch (e) {
            estados[id] = false;
          }
        }
      }

      await Future.delayed(const Duration(seconds: 3));
      return true;
    });
  }
}
