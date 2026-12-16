// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initRoute();
    });
  }

  Future<void> _initRoute() async {
    if (!Get.isRegistered<AuthController>()) return;
    final authController = Get.find<AuthController>();
    final hasToken = await authController.checkLoginStatus();
    if (!mounted) return;
    if (hasToken) {
      Get.offAllNamed('/inventory');
    } else {
      Get.offAllNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0B1120),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_rounded,
              size: 64,
              color: Color(0xFF06B6D4),
            ),
            SizedBox(height: 16),
            CircularProgressIndicator(color: Color(0xFF06B6D4)),
            SizedBox(height: 14),
            Text(
              'Memuat Gudang Sembako...',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
