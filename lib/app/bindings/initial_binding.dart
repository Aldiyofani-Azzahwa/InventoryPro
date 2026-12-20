import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/inventory_controller.dart';
import '../../data/repositories/auth_repository.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AuthRepository>()) {
      Get.put<AuthRepository>(LocalAuthRepository(), permanent: true);
    }
    if (!Get.isRegistered<AuthController>()) {
      Get.put<AuthController>(
        AuthController(repository: Get.find<AuthRepository>()),
        permanent: true,
      );
    }
    if (!Get.isRegistered<InventoryController>()) {
      Get.put<InventoryController>(InventoryController(), permanent: true);
    }
  }
}
