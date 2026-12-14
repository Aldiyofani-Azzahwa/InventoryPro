import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import '../services/auth_service.dart';

class AuthController extends GetxController {
  final AuthService _authService = AuthService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _tokenKey = 'auth_token';
  static const String _emailKey = 'auth_email';

  final RxBool isLoggedIn = false.obs;
  final RxBool isLoading = false.obs;
  final RxString userEmail = ''.obs;
  final RxString token = ''.obs;

  Future<bool> checkLoginStatus() async {
    final savedToken = await _secureStorage.read(key: _tokenKey);
    final savedEmail = await _secureStorage.read(key: _emailKey);

    if (savedToken != null && savedToken.isNotEmpty) {
      token.value = savedToken;
      isLoggedIn.value = true;
      userEmail.value = savedEmail ?? '';
      return true;
    } else {
      token.value = '';
      isLoggedIn.value = false;
      userEmail.value = '';
      return false;
    }
  }

  Future<String?> getToken() async {
    return await _secureStorage.read(key: _tokenKey);
  }

  Future<void> login(String email, String password) async {
    isLoading.value = true;
    try {
      final authToken = await _authService.login(email, password);
      await _secureStorage.write(key: _tokenKey, value: authToken);
      await _secureStorage.write(key: _emailKey, value: email.trim());

      token.value = authToken;
      isLoggedIn.value = true;
      userEmail.value = email.trim();

      Get.snackbar(
        'Login Berhasil',
        'Selamat datang di InventoryPro',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade700,
        colorText: Colors.white,
      );
      Get.offAllNamed('/inventory');
    } catch (e) {
      Get.snackbar(
        'Login Gagal',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> register(String email, String password) async {
    isLoading.value = true;
    try {
      final authToken = await _authService.register(email, password);
      await _secureStorage.write(key: _tokenKey, value: authToken);
      await _secureStorage.write(key: _emailKey, value: email.trim());

      token.value = authToken;
      isLoggedIn.value = true;
      userEmail.value = email.trim();

      Get.snackbar(
        'Registrasi Berhasil',
        'Akun berhasil dibuat & masuk ke InventoryPro',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade700,
        colorText: Colors.white,
      );
      Get.offAllNamed('/inventory');
    } catch (e) {
      Get.snackbar(
        'Registrasi Gagal',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _emailKey);
    token.value = '';
    isLoggedIn.value = false;
    userEmail.value = '';
    Get.offAllNamed('/login');
  }
}
