import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:inventory_pro/app/themes/app_theme.dart';
import 'package:inventory_pro/controllers/auth_controller.dart';
import 'package:inventory_pro/controllers/inventory_controller.dart';
import 'package:inventory_pro/data/repositories/auth_repository.dart';
import 'package:inventory_pro/main.dart';
import 'package:inventory_pro/models/stock_transaction_model.dart';
import 'package:inventory_pro/models/user_role.dart';
import 'package:inventory_pro/pages/inventory_page.dart';
import 'package:inventory_pro/widgets/product_form_dialog.dart';

void main() {
  // 1x1 PNG transparan valid dalam Base64 untuk simulasi hasil tangkapan kamera
  const samplePhotoBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

  late Directory tempDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = Directory.systemTemp.createTempSync('inventory_pro_test_');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          if (methodCall.method == 'getApplicationDocumentsDirectory') {
            return tempDir.path;
          }
          return null;
        });
    await GetStorage.init();
  });

  tearDownAll(() async {
    await GetStorage().save();
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {
      // Pada Windows, RandomAccessFile GetStorage tetap terbuka hingga proses test selesai.
    }
  });

  setUp(() async {
    await GetStorage().erase();
    await GetStorage().save();
    Get.reset();
    Get.testMode = false;
  });

  tearDown(() {
    Get.testMode = false;
    Get.reset();
  });

  testWidgets(
    'SplashPage mengarahkan ke LoginPage bertema Koperasi Desa Merah Putih tanpa registrasi publik',
    (WidgetTester tester) async {
      final repo = LocalAuthRepository(usePlatformSecureStorage: false);
      Get.put<AuthRepository>(repo);
      Get.put(AuthController(repository: repo));
      Get.put(InventoryController());

      await tester.pumpWidget(const MyApp());
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(MyApp), findsOneWidget);
      expect(find.text('InventoryPro'), findsOneWidget);
      expect(find.text('Koperasi Desa Merah Putih'), findsOneWidget);
      // Sesuai PROJECT.md §3.3: tidak ada registrasi publik pilih role di halaman login.
      expect(find.text('Daftar Akun'), findsNothing);
    },
  );

  testWidgets(
    'Dashboard membedakan menu Admin (Kelola Pengguna & Laporan) vs Petugas Gudang',
    (WidgetTester tester) async {
      Get.testMode = true;
      final repo = LocalAuthRepository(usePlatformSecureStorage: false);
      final auth = Get.put(AuthController(repository: repo));
      Get.put(InventoryController());

      // Login sebagai Petugas Gudang
      final errPetugas = await auth.login('petugas@koperasi.id', 'petugas123');
      expect(errPetugas, isNull);

      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.lightTheme, home: const InventoryPage()),
      );
      await tester.pump();

      expect(find.text('PETUGAS'), findsOneWidget);
      expect(find.text('Laporan Ringkas'), findsNothing);
      expect(find.text('Barang Baru'), findsNothing);
      expect(find.text('Kelola Pengguna'), findsNothing);

      // Login sebagai Admin
      final errAdmin = await auth.login('admin@koperasi.id', 'admin123');
      expect(errAdmin, isNull);
      await tester.pump();

      expect(find.text('ADMIN'), findsOneWidget);
      expect(find.text('Laporan Ringkas'), findsOneWidget);
      expect(find.text('Barang Baru'), findsOneWidget);
      expect(find.text('Kelola Pengguna'), findsOneWidget);
    },
  );

  test(
    'Alur Auth Meeting 11: hash tanpa plaintext, Admin buat Petugas, otorisasi berlapis, nonaktifkan akun & profil',
    () async {
      Get.testMode = true;
      final box = GetStorage();
      final repo = LocalAuthRepository(
        usePlatformSecureStorage: false,
        localBox: box,
      );
      final auth = Get.put(AuthController(repository: repo));

      // Password salah ditolak
      final wrongPass = await auth.login('admin@koperasi.id', 'salah999');
      expect(wrongPass, isNotNull);
      expect(auth.isLoggedIn.value, isFalse);

      // Admin login berhasil
      final adminErr = await auth.login('admin@koperasi.id', 'admin123');
      expect(adminErr, isNull);
      expect(auth.isAdmin, isTrue);

      // Pastikan tidak ada password plaintext tersimpan di storage lokal
      final rawCreds = jsonEncode(box.read('koperasi_credentials_v2'));
      expect(rawCreds.contains('admin123'), isFalse);
      expect(rawCreds.contains('petugas123'), isFalse);

      // Admin membuat akun karyawan baru -> otomatis role petugas
      final createErr = await auth.createPetugasAccount(
        name: 'Siti Aminah',
        email: 'siti@koperasi.id',
        password: 'rahasia123',
      );
      expect(createErr, isNull);

      final rawCredsAfter = jsonEncode(box.read('koperasi_credentials_v2'));
      expect(rawCredsAfter.contains('rahasia123'), isFalse);

      // Login sebagai akun Petugas baru
      await auth.logout();
      expect(auth.isLoggedIn.value, isFalse);

      final sitiLoginErr = await auth.login('siti@koperasi.id', 'rahasia123');
      expect(sitiLoginErr, isNull);
      expect(auth.userRole.value, UserRole.petugas);
      expect(auth.isAdmin, isFalse);

      // Petugas ditolak saat mencoba mengakses atau membuat akun pengguna (otorisasi logic)
      final deniedList = await auth.loadUsers();
      expect(deniedList, isNotNull);
      final deniedCreate = await auth.createPetugasAccount(
        name: 'Akun Ilegal',
        email: 'ilegal@koperasi.id',
        password: 'password123',
      );
      expect(deniedCreate, isNotNull);

      // Petugas boleh ubah nama profil pribadi, role tetap petugas
      final profileErr = await auth.updateOwnProfile(name: 'Siti A. Gudang');
      expect(profileErr, isNull);
      expect(auth.userName.value, 'Siti A. Gudang');
      expect(auth.userRole.value, UserRole.petugas);

      final sitiId = auth.currentUser.value!.id;

      // Admin menonaktifkan akun Siti -> Siti tidak bisa login lagi
      await auth.login('admin@koperasi.id', 'admin123');
      final disableErr = await auth.setUserActiveStatus(
        userId: sitiId,
        isActive: false,
      );
      expect(disableErr, isNull);

      // Admin tidak boleh menonaktifkan dirinya sendiri
      final selfDisableErr = await auth.setUserActiveStatus(
        userId: auth.currentUser.value!.id,
        isActive: false,
      );
      expect(selfDisableErr, isNotNull);

      await auth.logout();
      final blockedLogin = await auth.login('siti@koperasi.id', 'rahasia123');
      expect(blockedLogin, isNotNull);
      expect(auth.isLoggedIn.value, isFalse);
    },
  );

  test(
    'Hak akses Petugas vs Admin dan mutasi stok + foto kamera berjalan akurat',
    () async {
      Get.testMode = true;
      final repo = LocalAuthRepository(usePlatformSecureStorage: false);
      final auth = Get.put(AuthController(repository: repo));
      final inventory = Get.put(InventoryController());

      // Login sebagai Petugas
      await auth.login('petugas@koperasi.id', 'petugas123');
      expect(auth.isLoggedIn.value, isTrue);
      expect(auth.userRole.value, UserRole.petugas);
      expect(auth.isAdmin, isFalse);

      // Petugas ditolak saat menambah atau menghapus master barang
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

      // Petugas diizinkan mencatat Stok Masuk beserta foto bukti kamera
      final beforeStock = inventory.products.first.stock;
      final stockInRes = inventory.recordStockTransaction(
        productId: firstId,
        type: TransactionType.stockIn,
        quantity: 5,
        partnerOrTarget: 'Supplier Koperasi Nusantara',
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
        partnerOrTarget: 'Unit Toko',
      );
      expect(overOutRes.success, isFalse);

      // Login sebagai Admin -> boleh tambah barang baru & picu notifikasi stok menipis
      await auth.login('admin@koperasi.id', 'admin123');
      expect(auth.isAdmin, isTrue);

      final addErr = inventory.addProduct(
        sku: 'BRS007',
        name: 'Beras Koperasi Merah Putih 10kg',
        category: 'Beras',
        unit: 'Karung',
        initialStock: 12,
        minStock: 10,
        photoBase64: samplePhotoBase64,
      );
      expect(addErr, isNull);

      final added = inventory.products.firstWhere((p) => p.sku == 'BRS007');
      expect(added.isLowStock, isFalse);

      final lowStockRes = inventory.recordStockTransaction(
        productId: added.id,
        type: TransactionType.stockOut,
        quantity: 4,
        partnerOrTarget: 'Anggota Koperasi',
        photoBase64: samplePhotoBase64,
      );
      expect(lowStockRes.success, isTrue);
      expect(lowStockRes.triggeredLowStock, isTrue);
      expect(lowStockRes.updatedProduct?.stock, 8);
    },
  );

  test(
    'Kode barang (SKU) terbuat otomatis sesuai kategori dan naik berurutan',
    () async {
      Get.testMode = true;
      final repo = LocalAuthRepository(usePlatformSecureStorage: false);
      final auth = Get.put(AuthController(repository: repo));
      final inventory = Get.put(InventoryController());

      await auth.login('admin@koperasi.id', 'admin123');

      // Seed awal sudah memiliki BRS-001, MYK-001, GLA-001, TPG-001, TLR-001, MIE-001
      expect(inventory.generateNextSku('Beras'), 'BRS-002');
      expect(inventory.generateNextSku('Minyak Goreng'), 'MYK-002');
      expect(inventory.generateNextSku('Bumbu & Lainnya'), 'BMB-001');

      // Tambah barang tanpa mengisi SKU -> otomatis menjadi BMB-001
      final err1 = inventory.addProduct(
        name: 'Garam Halus Beryodium',
        category: 'Bumbu & Lainnya',
        unit: 'Pak',
        initialStock: 25,
        minStock: 10,
      );
      expect(err1, isNull);
      expect(inventory.products.first.sku, 'BMB-001');

      // Berikutnya untuk kategori yang sama -> BMB-002
      expect(inventory.generateNextSku('Bumbu & Lainnya'), 'BMB-002');
      final err2 = inventory.addProduct(
        name: 'Kecap Manis Botol',
        category: 'Bumbu & Lainnya',
        unit: 'Dus',
        initialStock: 10,
        minStock: 4,
      );
      expect(err2, isNull);
      expect(inventory.products.first.sku, 'BMB-002');
    },
  );

  testWidgets(
    'Dialog Tambah Barang otomatis mengisi dan mengubah kode barang saat kategori diganti',
    (WidgetTester tester) async {
      Get.testMode = true;
      final repo = LocalAuthRepository(usePlatformSecureStorage: false);
      final auth = Get.put(AuthController(repository: repo));
      Get.put(InventoryController());
      await auth.login('admin@koperasi.id', 'admin123');

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showProductFormDialog(context),
                child: const Text('Buka Form'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      // Kategori default Beras -> SKU otomatis BRS-002
      expect(find.text('BRS-002'), findsOneWidget);
      expect(find.text('OTOMATIS'), findsOneWidget);

      // Ganti kategori ke Gula -> SKU otomatis berubah ke GLA-002
      await tester.tap(find.byType(DropdownButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gula').last);
      await tester.pumpAndSettle();

      expect(find.text('GLA-002'), findsOneWidget);
    },
  );
}
