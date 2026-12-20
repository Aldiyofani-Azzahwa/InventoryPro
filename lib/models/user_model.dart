import 'user_role.dart';

/// Model profil pengguna InventoryPro sesuai rancangan tabel `users` pada PROJECT.md.
/// Tidak pernah menyimpan password plaintext.
class UserModel {
  final String id;
  final String? authUid;
  final String name;
  final String email;
  final UserRole role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.id,
    this.authUid,
    required this.name,
    required this.email,
    required this.role,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isAdmin => role == UserRole.admin;
  bool get isPetugas => role == UserRole.petugas;

  UserModel copyWith({
    String? id,
    String? authUid,
    String? name,
    String? email,
    UserRole? role,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      authUid: authUid ?? this.authUid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'auth_uid': authUid,
      'name': name,
      'email': email,
      'role': role.key,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final now = DateTime.now();
    return UserModel(
      id: map['id']?.toString() ?? '',
      authUid: map['auth_uid']?.toString(),
      name: map['name']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: UserRole.fromKey(map['role']?.toString()),
      isActive: map['is_active'] is bool
          ? map['is_active'] as bool
          : (map['is_active']?.toString() != 'false' &&
              map['is_active']?.toString() != '0'),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ?? now,
      updatedAt:
          DateTime.tryParse(map['updated_at']?.toString() ?? '') ?? now,
    );
  }
}
