import 'package:flutter/material.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int currentPage = 0;

  final List<OnboardingItem> _items = [
    OnboardingItem(
      description:
          'Monitorea vibraciones estructurales y recibe alertas mediante sensores IoT.',
      title: 'Protege tu entorno en tiempo real',
    ),
    OnboardingItem(
      description:
          'Visualiza datos en tiempo real de sensores instalados en estructuras.',
      title: 'Monitoreo continuo 24/7',
    ),
    OnboardingItem(
      description:
          'Obtén notificaciones cuando se detecten vibraciones peligrosas.',
      title: 'Recibe alertas inmediatas',
    ),
  ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Onboarding screen')));
  }
}

class OnboardingItem {
  final String title;
  final String description;

  OnboardingItem({required this.description, required this.title});
}
