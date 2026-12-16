import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:inventory_pro/controllers/auth_controller.dart';
import 'package:inventory_pro/controllers/inventory_controller.dart';
import 'package:inventory_pro/main.dart';
import 'package:inventory_pro/models/stock_transaction_model.dart';
import 'package:inventory_pro/models/user_role.dart';
import 'package:inventory_pro/pages/inventory_page.dart';

void main() {
  // 1x1 PNG transparan valid dalam Base64 untuk simulasi hasil tangkapan kamera
  const samplePhotoBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

  tearDown(() {
    Get.testMode = false;
    Get.reset();
  });

  testWidgets('SplashPage mengarahkan ke LoginPage dan merender UI Gudang Sembako', (
    WidgetTester tester,
  ) async {
    Get.testMode = false;
    Get.reset();
    Get.put(AuthController(usePlatformSecureStorage: false));
    Get.put(InventoryController());

    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(MyApp), findsOneWidget);
    expect(find.text('InventoryPro'), findsOneWidget);
    expect(find.text('Manajemen Stok Gudang Sembako'), findsOneWidget);
  });

  testWidgets('InventoryPage menampilkan tab Laporan Ringkas untuk Admin dan menyembunyikannya untuk Karyawan', (
    WidgetTester tester,
  ) async {
    Get.reset();
    Get.testMode = true;
    final auth = Get.put(AuthController(usePlatformSecureStorage: false));
    Get.put(InventoryController());

    // Render sebagai Karyawan -> tidak ada tab Laporan Ringkas & tidak ada tombol Barang Baru
    await auth.login('karyawan@sembako.id', 'karyawan123');
    await tester.pumpWidget(const GetMaterialApp(home: InventoryPage()));
    await tester.pump();

    expect(find.text('KARYAWAN'), findsOneWidget);
    expect(find.text('Laporan Ringkas'), findsNothing);
    expect(find.text('Barang Baru'), findsNothing);

    // Ubah sesi ke Admin -> muncul tab Laporan Ringkas & tombol Barang Baru
    await auth.login('admin@sembako.id', 'admin123');
    await tester.pump();

    expect(find.text('ADMIN'), findsOneWidget);
    expect(find.text('Laporan Ringkas'), findsOneWidget);
    expect(find.text('Barang Baru'), findsOneWidget);
  });

  test('Hak akses Karyawan vs Admin dan mutasi stok + foto kamera berjalan akurat', () async {
    Get.reset();
    Get.testMode = true;
    final auth = Get.put(AuthController(usePlatformSecureStorage: false));
    final inventory = Get.put(InventoryController());

    // Login sebagai Karyawan
    await auth.login('karyawan@sembako.id', 'karyawan123');
    expect(auth.isLoggedIn.value, isTrue);
    expect(auth.userRole.value, UserRole.karyawan);
    expect(auth.isAdmin, isFalse);

    // Karyawan ditolak saat menambah atau menghapus master barang
    final deniedAdd = inventory.addProduct(
      sku: 'SMB-999',
      name: 'Garam Dapur Halus',
      category: 'Bumbu & Lainnya',
      unit: 'Pak',
      initialStock: 20,
      minStock: 5,
    );
    expect(deniedAdd, isNotNull);

    final firstId = inventory.products.first.id;
    final deniedDelete = inventory.deleteProduct(firstId);
    expect(deniedDelete, isNotNull);

    // Karyawan diizinkan mencatat Stok Masuk beserta foto bukti kamera
    final beforeStock = inventory.products.first.stock;
    final stockInRes = inventory.recordStockTransaction(
      productId: firstId,
      type: TransactionType.stockIn,
      quantity: 5,
      partnerOrTarget: 'Supplier Sembako Nusantara',
      photoBase64: samplePhotoBase64,
    );
    expect(stockInRes.success, isTrue);
    expect(inventory.products.first.stock, beforeStock + 5);
    expect(inventory.products.first.hasPhoto, isTrue);
    expect(
      inventory.products.first.photoBytes,
      equals(base64Decode(samplePhotoBase64)),
    );

    // Stok keluar melebihi stok wajib ditolak
    final overOutRes = inventory.recordStockTransaction(
      productId: firstId,
      type: TransactionType.stockOut,
      quantity: 9999,
      partnerOrTarget: 'Toko Cabang',
    );
    expect(overOutRes.success, isFalse);

    // Login sebagai Admin -> boleh tambah barang baru & picu notifikasi stok menipis
    await auth.login('admin@sembako.id', 'admin123');
    expect(auth.isAdmin, isTrue);

    final addErr = inventory.addProduct(
      sku: 'SMB-777',
      name: 'Susu Kental Manis Karton',
      category: 'Bumbu & Lainnya',
      unit: 'Dus',
      initialStock: 12,
      minStock: 10,
      photoBase64: samplePhotoBase64,
    );
    expect(addErr, isNull);

    final added = inventory.products.firstWhere((p) => p.sku == 'SMB-777');
    expect(added.isLowStock, isFalse);

    // Kurangi stok hingga menyentuh/di bawah batas minimum -> wajib memicu low stock alert
    final lowStockRes = inventory.recordStockTransaction(
      productId: added.id,
      type: TransactionType.stockOut,
      quantity: 4,
      partnerOrTarget: 'Warung Sembako Jaya',
      photoBase64: samplePhotoBase64,
    );
    expect(lowStockRes.success, isTrue);
    expect(lowStockRes.triggeredLowStock, isTrue);
    expect(lowStockRes.updatedProduct?.stock, 8);
  });
}
