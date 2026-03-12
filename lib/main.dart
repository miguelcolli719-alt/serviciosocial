import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:serviciosocial/controllers/auth_controller.dart';
import 'package:serviciosocial/controllers/navigation_controller.dart';
import 'package:serviciosocial/controllers/theme_controller.dart';
import 'package:serviciosocial/firebase_options.dart';
import 'package:serviciosocial/utils/app_themes.dart';
import 'package:serviciosocial/view/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await GetStorage.init();
  Get.put(ThemeController());
  Get.put(AuthController());
  Get.put(NavigationController());
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sismos Demo',
      theme: AppThemes.light,
      darkTheme: AppThemes.dark,
      themeMode: themeController.Theme,
      defaultTransition: Transition.fade,
      home: SplashScreen(),
    );
  }
}
