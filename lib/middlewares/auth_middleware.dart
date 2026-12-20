import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../app/routes/app_routes.dart';
import '../controllers/auth_controller.dart';

class AuthMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    if (!Get.isRegistered<AuthController>()) {
      return const RouteSettings(name: AppRoutes.login);
    }
    final authController = Get.find<AuthController>();
    if (!authController.isLoggedIn.value ||
        authController.currentUser.value == null) {
      return const RouteSettings(name: AppRoutes.login);
    }
    return null;
  }
}
