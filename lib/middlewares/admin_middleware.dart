import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../app/routes/app_routes.dart';
import '../controllers/auth_controller.dart';

/// Guard otorisasi rute khusus Admin (misalnya Manajemen Pengguna).
class AdminMiddleware extends GetMiddleware {
  @override
  int? get priority => 2;

  @override
  RouteSettings? redirect(String? route) {
    if (!Get.isRegistered<AuthController>()) {
      return const RouteSettings(name: AppRoutes.login);
    }
    final authController = Get.find<AuthController>();
    if (!authController.isLoggedIn.value) {
      return const RouteSettings(name: AppRoutes.login);
    }
    if (!authController.isAdmin) {
      return const RouteSettings(name: AppRoutes.inventory);
    }
    return null;
  }
}
