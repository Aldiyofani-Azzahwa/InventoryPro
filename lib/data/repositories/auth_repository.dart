import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_storage/get_storage.dart';
import '../../models/user_model.dart';
import '../../models/user_role.dart';

class AuthSession {
  final String token;
  final UserModel user;

  const AuthSession({required this.token, required this.user});
}

/// Kontrak repository autentikasi & manajemen pengguna.
/// Didesain modular agar pada Meeting 14 implementasi lokal ini dapat
/// diganti atau disinkronkan dengan FirebaseAuthRepository tanpa mengubah UI.
abstract class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  Future<AuthSession?> restoreSession();

  Future<void> logout();

  Future<List<UserModel>> getAllUsers({required UserModel actor});

  /// Hanya Admin yang dapat membuat akun baru, dan role selalu dikunci ke `petugas`.
  Future<UserModel> createEmployeeAccount({
    required UserModel actor,
    required String name,
    required String email,
    required String password,
  });

  /// Hanya Admin yang dapat mengubah data akun karyawan (nama, email, atau reset password).
  Future<UserModel> updateEmployeeAccount({
    required UserModel actor,
    required String userId,
    required String name,
    required String email,
    String? newPassword,
  });

  /// Hanya Admin yang dapat mengaktifkan atau menonaktifkan akun pengguna.
  Future<UserModel> setUserActiveStatus({
    required UserModel actor,
    required String userId,
    required bool isActive,
  });

  /// Pengguna (Admin maupun Petugas) hanya dapat mengubah profil pribadinya sendiri
  /// tanpa pernah bisa mengubah role.
  Future<UserModel> updateOwnProfile({
    required UserModel actor,
    required String name,
    String? currentPassword,
    String? newPassword,
  });
}

/// Implementasi lokal aman (tanpa password plaintext) menggunakan salted SHA-256
/// untuk tahap sebelum integrasi Firebase Authentication (Meeting 14).
class LocalAuthRepository implements AuthRepository {
  final bool usePlatformSecureStorage;
  final FlutterSecureStorage _secureStorage;
  final GetStorage _localBox;

  LocalAuthRepository({
    this.usePlatformSecureStorage = true,
    FlutterSecureStorage? secureStorage,
    GetStorage? localBox,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _localBox = localBox ?? GetStorage();

  static const String _usersStorageKey = 'koperasi_users_v2';
  static const String _credentialsStorageKey = 'koperasi_credentials_v2';
  static const String _legacyPlaintextUsersKey = 'registered_users_v1';

  static const String _sessionTokenKey = 'koperasi_auth_token_v2';
  static const String _sessionUserIdKey = 'koperasi_auth_user_id_v2';

  static const String defaultAdminEmail = 'admin@koperasi.id';
  static const String defaultPetugasEmail = 'petugas@koperasi.id';

  void ensureInitialized() {
    // Hapus storage versi lama yang menyimpan password plaintext jika masih ada.
    if (_localBox.hasData(_legacyPlaintextUsersKey)) {
      _localBox.remove(_legacyPlaintextUsersKey);
    }

    final existingUsers = _readUsers();
    final existingCreds = _readCredentials();

    if (existingUsers.isEmpty) {
      final now = DateTime.now();
      const adminId = 'usr-admin-001';
      const petugasId = 'usr-petugas-001';

      final admin = UserModel(
        id: adminId,
        name: 'Admin Koperasi Merah Putih',
        email: defaultAdminEmail,
        role: UserRole.admin,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );

      final petugas = UserModel(
        id: petugasId,
        name: 'Petugas Gudang Utama',
        email: defaultPetugasEmail,
        role: UserRole.petugas,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );

      _saveUsers([admin, petugas]);
      existingCreds[adminId] = _createPasswordRecord('admin123');
      existingCreds[petugasId] = _createPasswordRecord('petugas123');
      _saveCredentials(existingCreds);
    }
  }

  Map<String, String> _createPasswordRecord(String rawPassword) {
    final salt = _generateSalt();
    final hash = _hashPassword(rawPassword, salt);
    return {'salt': salt, 'hash': hash};
  }

  String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final input = utf8.encode('$salt::$password::koperasi-merah-putih');
    return sha256.convert(input).toString();
  }

  bool _verifyPassword(String rawPassword, Map<String, dynamic>? record) {
    if (record == null) return false;
    final salt = record['salt']?.toString();
    final storedHash = record['hash']?.toString();
    if (salt == null || storedHash == null || salt.isEmpty) return false;
    return _hashPassword(rawPassword, salt) == storedHash;
  }

  List<UserModel> _readUsers() {
    final raw = _localBox.read<dynamic>(_usersStorageKey);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => UserModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }
    return <UserModel>[];
  }

  void _saveUsers(List<UserModel> users) {
    _localBox.write(_usersStorageKey, users.map((u) => u.toMap()).toList());
  }

  Map<String, Map<String, dynamic>> _readCredentials() {
    final raw = _localBox.read<dynamic>(_credentialsStorageKey);
    if (raw is Map) {
      final result = <String, Map<String, dynamic>>{};
      raw.forEach((k, v) {
        if (v is Map) {
          result[k.toString()] = Map<String, dynamic>.from(v);
        }
      });
      return result;
    }
    return <String, Map<String, dynamic>>{};
  }

  void _saveCredentials(Map<String, Map<String, dynamic>> creds) {
    _localBox.write(_credentialsStorageKey, creds);
  }

  Future<String?> _readSessionValue(String key) async {
    if (usePlatformSecureStorage) {
      try {
        final secureVal = await _secureStorage.read(key: key);
        if (secureVal != null && secureVal.isNotEmpty) {
          return secureVal;
        }
      } catch (_) {
        // Fallback aman ke GetStorage bila secure storage platform tidak tersedia.
      }
    }
    final localVal = _localBox.read<dynamic>('session_$key');
    return localVal?.toString();
  }

  Future<void> _writeSessionValue(String key, String value) async {
    unawaited(_localBox.write('session_$key', value));
    if (usePlatformSecureStorage) {
      try {
        await _secureStorage.write(key: key, value: value);
      } catch (_) {
        // Abaikan jika plugin platform tidak tersedia (misal pada test VM).
      }
    }
  }

  Future<void> _deleteSessionValue(String key) async {
    unawaited(_localBox.remove('session_$key'));
    if (usePlatformSecureStorage) {
      try {
        await _secureStorage.delete(key: key);
      } catch (_) {
        // Abaikan jika plugin platform tidak tersedia.
      }
    }
  }

  void _assertAdmin(UserModel actor) {
    ensureInitialized();
    final users = _readUsers();
    final freshActor = users.where((u) => u.id == actor.id).firstOrNull;
    if (freshActor == null || !freshActor.isActive || !freshActor.isAdmin) {
      throw Exception(
        'Akses ditolak: Hanya Admin aktif yang berwenang melakukan tindakan ini.',
      );
    }
  }

  void _validateEmailFormat(String email) {
    final clean = email.trim();
    if (clean.isEmpty || !clean.contains('@') || !clean.contains('.')) {
      throw Exception('Format email tidak valid.');
    }
  }

  void _validatePasswordStrength(String password) {
    if (password.length < 6) {
      throw Exception('Password minimal 6 karakter.');
    }
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    ensureInitialized();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw Exception('Email dan password wajib diisi.');
    }

    final users = _readUsers();
    final user = users
        .where((u) => u.email.toLowerCase() == normalizedEmail)
        .firstOrNull;

    if (user == null) {
      throw Exception('Email atau password salah.');
    }

    final creds = _readCredentials();
    if (!_verifyPassword(password, creds[user.id])) {
      throw Exception('Email atau password salah.');
    }

    if (!user.isActive) {
      throw Exception(
        'Akun Anda sedang dinonaktifkan oleh Admin. Hubungi pengelola koperasi.',
      );
    }

    final token =
        'kdmp-${user.role.key}-${DateTime.now().millisecondsSinceEpoch}';
    await _writeSessionValue(_sessionTokenKey, token);
    await _writeSessionValue(_sessionUserIdKey, user.id);

    return AuthSession(token: token, user: user);
  }

  @override
  Future<AuthSession?> restoreSession() async {
    ensureInitialized();
    final token = await _readSessionValue(_sessionTokenKey);
    final userId = await _readSessionValue(_sessionUserIdKey);

    if (token == null ||
        token.isEmpty ||
        userId == null ||
        userId.isEmpty) {
      return null;
    }

    final users = _readUsers();
    final user = users.where((u) => u.id == userId).firstOrNull;
    if (user == null || !user.isActive) {
      await logout();
      return null;
    }

    return AuthSession(token: token, user: user);
  }

  @override
  Future<void> logout() async {
    await _deleteSessionValue(_sessionTokenKey);
    await _deleteSessionValue(_sessionUserIdKey);
  }

  @override
  Future<List<UserModel>> getAllUsers({required UserModel actor}) async {
    _assertAdmin(actor);
    final users = _readUsers();
    users.sort((a, b) {
      if (a.role != b.role) {
        return a.isAdmin ? -1 : 1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return users;
  }

  @override
  Future<UserModel> createEmployeeAccount({
    required UserModel actor,
    required String name,
    required String email,
    required String password,
  }) async {
    _assertAdmin(actor);

    final cleanName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (cleanName.length < 2) {
      throw Exception('Nama lengkap minimal 2 karakter.');
    }
    _validateEmailFormat(normalizedEmail);
    _validatePasswordStrength(password);

    final users = _readUsers();
    final duplicate = users.any(
      (u) => u.email.toLowerCase() == normalizedEmail,
    );
    if (duplicate) {
      throw Exception('Email $normalizedEmail sudah terdaftar.');
    }

    final now = DateTime.now();
    final newUser = UserModel(
      id: 'usr-${now.microsecondsSinceEpoch}',
      name: cleanName,
      email: normalizedEmail,
      // Sesuai PROJECT.md §3.3: akun karyawan baru selalu dibuat dengan role `petugas`.
      role: UserRole.petugas,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    users.add(newUser);
    _saveUsers(users);

    final creds = _readCredentials();
    creds[newUser.id] = _createPasswordRecord(password);
    _saveCredentials(creds);

    return newUser;
  }

  @override
  Future<UserModel> updateEmployeeAccount({
    required UserModel actor,
    required String userId,
    required String name,
    required String email,
    String? newPassword,
  }) async {
    _assertAdmin(actor);

    final cleanName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (cleanName.length < 2) {
      throw Exception('Nama lengkap minimal 2 karakter.');
    }
    _validateEmailFormat(normalizedEmail);

    final users = _readUsers();
    final idx = users.indexWhere((u) => u.id == userId);
    if (idx == -1) {
      throw Exception('Akun pengguna tidak ditemukan.');
    }

    final duplicate = users.any(
      (u) => u.id != userId && u.email.toLowerCase() == normalizedEmail,
    );
    if (duplicate) {
      throw Exception('Email $normalizedEmail sudah dipakai akun lain.');
    }

    final updated = users[idx].copyWith(
      name: cleanName,
      email: normalizedEmail,
      updatedAt: DateTime.now(),
    );
    users[idx] = updated;
    _saveUsers(users);

    if (newPassword != null && newPassword.trim().isNotEmpty) {
      _validatePasswordStrength(newPassword.trim());
      final creds = _readCredentials();
      creds[userId] = _createPasswordRecord(newPassword.trim());
      _saveCredentials(creds);
    }

    return updated;
  }

  @override
  Future<UserModel> setUserActiveStatus({
    required UserModel actor,
    required String userId,
    required bool isActive,
  }) async {
    _assertAdmin(actor);

    if (actor.id == userId && !isActive) {
      throw Exception('Admin tidak dapat menonaktifkan akun dirinya sendiri.');
    }

    final users = _readUsers();
    final idx = users.indexWhere((u) => u.id == userId);
    if (idx == -1) {
      throw Exception('Akun pengguna tidak ditemukan.');
    }

    final updated = users[idx].copyWith(
      isActive: isActive,
      updatedAt: DateTime.now(),
    );
    users[idx] = updated;
    _saveUsers(users);
    return updated;
  }

  @override
  Future<UserModel> updateOwnProfile({
    required UserModel actor,
    required String name,
    String? currentPassword,
    String? newPassword,
  }) async {
    ensureInitialized();
    final cleanName = name.trim();
    if (cleanName.length < 2) {
      throw Exception('Nama lengkap minimal 2 karakter.');
    }

    final users = _readUsers();
    final idx = users.indexWhere((u) => u.id == actor.id);
    if (idx == -1 || !users[idx].isActive) {
      throw Exception('Sesi pengguna tidak valid atau akun dinonaktifkan.');
    }

    if (newPassword != null && newPassword.isNotEmpty) {
      _validatePasswordStrength(newPassword);
      final creds = _readCredentials();
      if (currentPassword == null ||
          !_verifyPassword(currentPassword, creds[actor.id])) {
        throw Exception('Password saat ini tidak sesuai.');
      }
      creds[actor.id] = _createPasswordRecord(newPassword);
      _saveCredentials(creds);
    }

    // Role sengaja tidak dapat diubah melalui pembaruan profil pribadi.
    final updated = users[idx].copyWith(
      name: cleanName,
      updatedAt: DateTime.now(),
    );
    users[idx] = updated;
    _saveUsers(users);
    return updated;
  }
}
