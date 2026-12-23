import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/routes/app_routes.dart';
import '../app/themes/app_theme.dart';
import '../data/repositories/auth_repository.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';

class AuthController extends GetxController {
  final AuthRepository _repository;

  AuthController({
    AuthRepository? repository,
    bool usePlatformSecureStorage = true,
  }) : _repository =
            repository ??
            LocalAuthRepository(
              usePlatformSecureStorage: usePlatformSecureStorage,
            );

  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  final RxBool isLoggedIn = false.obs;
  final RxBool isLoading = false.obs;
  final RxString userEmail = ''.obs;
  final RxString userName = ''.obs;
  final RxString token = ''.obs;
  final Rx<UserRole> userRole = UserRole.petugas.obs;

  final RxList<UserModel> managedUsers = <UserModel>[].obs;
  final RxBool isLoadingUsers = false.obs;

  bool get isAdmin =>
      currentUser.value?.isAdmin == true &&
      currentUser.value?.isActive == true;
  bool get isPetugas =>
      currentUser.value?.isPetugas == true &&
      currentUser.value?.isActive == true;

  @override
  void onInit() {
    super.onInit();
    if (_repository is LocalAuthRepository) {
      _repository.ensureInitialized();
    }
  }

  void _applySession(AuthSession session) {
    currentUser.value = session.user;
    token.value = session.token;
    isLoggedIn.value = true;
    userEmail.value = session.user.email;
    userName.value = session.user.name;
    userRole.value = session.user.role;
  }

  void _clearLocalState() {
    currentUser.value = null;
    token.value = '';
    isLoggedIn.value = false;
    userEmail.value = '';
    userName.value = '';
    userRole.value = UserRole.petugas;
    managedUsers.clear();
  }

  Future<bool> checkLoginStatus() async {
    final session = await _repository.restoreSession();
    if (session != null) {
      _applySession(session);
      return true;
    }
    _clearLocalState();
    return false;
  }

  Future<String?> login(
    String email,
    String password, {
    bool autoNavigate = true,
  }) async {
    isLoading.value = true;
    try {
      final session = await _repository.login(
        email: email,
        password: password,
      );
      _applySession(session);

      if (!Get.testMode && autoNavigate) {
        Get.offAllNamed(AppRoutes.inventory);
        showLoginSuccessSnackbar(session.user);
      }
      return null;
    } catch (e) {
      final msg = _cleanError(e);
      if (autoNavigate) {
        _showSafeSnackbar(
          title: 'Login Gagal',
          message: msg,
          backgroundColor: AppColors.danger,
        );
      }
      return msg;
    } finally {
      isLoading.value = false;
    }
  }

  void showLoginSuccessSnackbar(UserModel user) {
    _showSafeSnackbar(
      title: 'Login Berhasil (${user.role.shortLabel})',
      message: 'Selamat datang, ${user.name}',
      backgroundColor: AppColors.success,
    );
  }

  Future<void> logout() async {
    await _repository.logout();
    _clearLocalState();
    if (!Get.testMode) {
      Get.offAllNamed(AppRoutes.login);
    }
  }

  Future<String?> loadUsers() async {
    final actor = currentUser.value;
    if (actor == null || !actor.isAdmin) {
      managedUsers.clear();
      return 'Akses ditolak: Hanya Admin yang dapat melihat daftar pengguna.';
    }

    isLoadingUsers.value = true;
    try {
      final list = await _repository.getAllUsers(actor: actor);
      managedUsers.assignAll(list);
      return null;
    } catch (e) {
      return _cleanError(e);
    } finally {
      isLoadingUsers.value = false;
    }
  }

  /// Hanya Admin yang dapat membuat akun karyawan/Petugas Gudang baru.
  Future<String?> createPetugasAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final actor = currentUser.value;
    if (actor == null || !actor.isAdmin) {
      return 'Akses ditolak: Hanya Admin yang dapat membuat akun Petugas Gudang.';
    }

    try {
      await _repository.createEmployeeAccount(
        actor: actor,
        name: name,
        email: email,
        password: password,
      );
      await loadUsers();
      return null;
    } catch (e) {
      return _cleanError(e);
    }
  }

  Future<String?> updateUserAccount({
    required String userId,
    required String name,
    required String email,
    String? newPassword,
  }) async {
    final actor = currentUser.value;
    if (actor == null || !actor.isAdmin) {
      return 'Akses ditolak: Hanya Admin yang dapat mengubah data akun pengguna.';
    }

    try {
      final updated = await _repository.updateEmployeeAccount(
        actor: actor,
        userId: userId,
        name: name,
        email: email,
        newPassword: newPassword,
      );
      if (actor.id == updated.id) {
        currentUser.value = updated;
        userName.value = updated.name;
        userEmail.value = updated.email;
      }
      await loadUsers();
      return null;
    } catch (e) {
      return _cleanError(e);
    }
  }

  Future<String?> setUserActiveStatus({
    required String userId,
    required bool isActive,
  }) async {
    final actor = currentUser.value;
    if (actor == null || !actor.isAdmin) {
      return 'Akses ditolak: Hanya Admin yang dapat mengubah status akun.';
    }

    try {
      await _repository.setUserActiveStatus(
        actor: actor,
        userId: userId,
        isActive: isActive,
      );
      await loadUsers();
      return null;
    } catch (e) {
      return _cleanError(e);
    }
  }

  Future<String?> updateOwnProfile({
    required String name,
    String? currentPassword,
    String? newPassword,
  }) async {
    final actor = currentUser.value;
    if (actor == null) {
      return 'Sesi tidak ditemukan. Silakan login kembali.';
    }

    try {
      final updated = await _repository.updateOwnProfile(
        actor: actor,
        name: name,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      currentUser.value = updated;
      userName.value = updated.name;
      return null;
    } catch (e) {
      return _cleanError(e);
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showSafeSnackbar({
    required String title,
    required String message,
    required Color backgroundColor,
  }) {
    if (Get.testMode || Get.overlayContext == null) return;
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: backgroundColor,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      borderRadius: 10,
      duration: const Duration(seconds: 3),
    );
  }
}
