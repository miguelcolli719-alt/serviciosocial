// lib/view/test_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TestScreen extends StatelessWidget {
  const TestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TEST WIFI')),
      body: const Center(child: Text('LLEGUÉ A SENSOR-WIFI')),
    );
  }
}
