import 'package:get/get.dart';
import '../../middlewares/admin_middleware.dart';
import '../../middlewares/auth_middleware.dart';
import '../../pages/inventory_page.dart';
import '../../pages/login_page.dart';
import '../../pages/profile_page.dart';
import '../../pages/splash_page.dart';
import '../../pages/user_management_page.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> routes = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginPage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 420),
    ),
    GetPage(
      name: AppRoutes.inventory,
      page: () => const InventoryPage(),
      middlewares: [AuthMiddleware()],
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 420),
    ),
    GetPage(
      name: AppRoutes.users,
      page: () => const UserManagementPage(),
      middlewares: [AuthMiddleware(), AdminMiddleware()],
      transition: Transition.rightToLeftWithFade,
      transitionDuration: const Duration(milliseconds: 280),
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfilePage(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeftWithFade,
      transitionDuration: const Duration(milliseconds: 280),
    ),
  ];
}
