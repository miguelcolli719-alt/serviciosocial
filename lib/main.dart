import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:serviciosocial/controllers/auth_controller.dart';
import 'package:serviciosocial/controllers/home_controller.dart';
import 'package:serviciosocial/controllers/navigation_controller.dart';
import 'package:serviciosocial/controllers/notificacion_controller.dart';
import 'package:serviciosocial/controllers/theme_controller.dart';
import 'package:serviciosocial/features/edit%20profile/views/agregar_sensor/controllers/bindings/sensor_name_bindings.dart';
import 'package:serviciosocial/features/edit%20profile/views/agregar_sensor/controllers/bindings/wifi_bindings.dart';
import 'package:serviciosocial/features/edit%20profile/views/screens/edit_profile_screen.dart';
import 'package:serviciosocial/firebase_options.dart';
import 'package:serviciosocial/utils/app_themes.dart';
import 'package:serviciosocial/view/agregar_sensor.dart';
import 'package:serviciosocial/view/main_screen.dart';
import 'package:serviciosocial/view/missensores_screen.dart';
import 'package:serviciosocial/view/sensor_name_screen.dart';
import 'package:serviciosocial/view/settings_screen.dart';
import 'package:serviciosocial/view/sign_up_screen.dart';
import 'package:serviciosocial/view/signin_screen.dart';
import 'package:serviciosocial/view/splash_screen.dart';
import 'package:serviciosocial/view/test_screen.dart';
import 'package:serviciosocial/view/wifi_scan_screen.dart';
import 'features/edit profile/views/agregar_sensor/controllers/bindings/descubrir_sensores_bindings.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await GetStorage.init();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  Get.put(ThemeController());
  Get.put(AuthController());
  Get.put(NavigationController());
  Get.put(NotificationController(), permanent: true);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'QSenseCore',
      theme: AppThemes.light,
      darkTheme: AppThemes.dark,
      themeMode: themeController.Theme,
      defaultTransition: Transition.fade,
      initialRoute: '/splash',
      getPages: [
        GetPage(name: '/splash', page: () => SplashScreen()),
        GetPage(name: '/login', page: () => SigninScreen()),
        GetPage(name: '/register', page: () => SignUpScreen()),
        GetPage(
          name: '/main',
          page: () => MainScreen(),
          binding: BindingsBuilder(() {
            Get.put(HomeController());
          }),
        ),
        GetPage(name: '/editarpefil', page: () => EditProfileScreen()),
        GetPage(name: '/configuracion', page: () => SettingsScreen()),
        GetPage(
          name: '/agregar-sensor',
          page: () => AgregarSensor(),
          binding: SensorDiscoveryBinding(),
        ),
        GetPage(
          name: '/sensor-nombre',
          page: () => const SensorNameScreen(),
          binding: SensorNameBinding(),
        ),
        GetPage(
          name: '/sensor-wifi',
          page: () => const WifiScanScreen(),
          binding: WifiBinding(),
        ),
        GetPage(name: '/mis-sensores', page: () => const MissensoresScreen()),
      ],
    );
  }
}
