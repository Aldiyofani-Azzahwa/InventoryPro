enum UserRole {
  admin,
  karyawan;

  String get key => name;

  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Admin Gudang';
      case UserRole.karyawan:
        return 'Karyawan Gudang';
    }
  }

  String get shortLabel {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.karyawan:
        return 'Karyawan';
    }
  }

  String get description {
    switch (this) {
      case UserRole.admin:
        return 'Kelola master sembako, stok masuk/keluar, kamera & laporan';
      case UserRole.karyawan:
        return 'Catat stok masuk/keluar, ambil foto kamera & pantau stok';
    }
  }

  static UserRole fromKey(String? raw) {
    if (raw == null) return UserRole.karyawan;
    switch (raw.trim().toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'karyawan':
      default:
        return UserRole.karyawan;
    }
  }
}
