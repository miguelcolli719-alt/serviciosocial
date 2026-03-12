import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/controllers/navigation_controller.dart';
import 'package:serviciosocial/controllers/theme_controller.dart';
import 'package:serviciosocial/view/account_screen.dart';
import 'package:serviciosocial/view/custom_bottom_navbar.dart';
import 'package:serviciosocial/view/historial_screen.dart';
import 'package:serviciosocial/view/home_screen.dart';
import 'package:serviciosocial/view/settings_screen.dart';
import 'package:serviciosocial/view/detalles_screen.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final NavigationController navigationController =
        Get.find<NavigationController>();
    return GetBuilder<ThemeController>(
      builder: (ThemeController) => Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: AnimatedSwitcher(
          duration: Duration(milliseconds: 200),
          child: Obx(
            () => IndexedStack(
              key: ValueKey(navigationController.currentIndex.value),
              index: navigationController.currentIndex.value,
              children: const [
                HomeScreen(),
                HistorialScreen(),
                DetallesScreen(),
                AccountScreen(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: const CustomBottomNavbar(),
      ),
    );
  }
}
