enum UserRole {
  admin,
  petugas;

  String get key => name;

  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Admin Gudang';
      case UserRole.petugas:
        return 'Petugas Gudang';
    }
  }

  String get shortLabel {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.petugas:
        return 'Petugas';
    }
  }

  String get description {
    switch (this) {
      case UserRole.admin:
        return 'Kelola master barang, kategori, supplier, pengguna, transaksi & laporan';
      case UserRole.petugas:
        return 'Catat transaksi barang masuk/keluar, ambil foto barang & pantau stok';
    }
  }

  /// Mendukung pembacaan key 'petugas' maupun key lama 'karyawan' agar data lama tetap kompatibel.
  static UserRole fromKey(String? raw) {
    if (raw == null) return UserRole.petugas;
    switch (raw.trim().toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'petugas':
      case 'karyawan':
      default:
        return UserRole.petugas;
    }
  }
}
