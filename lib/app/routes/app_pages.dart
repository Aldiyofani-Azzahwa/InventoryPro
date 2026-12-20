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
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginPage(),
    ),
    GetPage(
      name: AppRoutes.inventory,
      page: () => const InventoryPage(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.users,
      page: () => const UserManagementPage(),
      middlewares: [AuthMiddleware(), AdminMiddleware()],
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfilePage(),
      middlewares: [AuthMiddleware()],
    ),
  ];
}
