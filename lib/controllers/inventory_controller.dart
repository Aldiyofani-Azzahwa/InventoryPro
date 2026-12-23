import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../models/product_model.dart';
import '../models/stock_transaction_model.dart';
import '../models/user_role.dart';
import 'auth_controller.dart';

class TransactionResult {
  final bool success;
  final String message;
  final bool triggeredLowStock;
  final ProductModel? updatedProduct;

  const TransactionResult({
    required this.success,
    required this.message,
    this.triggeredLowStock = false,
    this.updatedProduct,
  });
}

class InventoryController extends GetxController {
  final GetStorage _box = GetStorage();

  static const String _productsKey = 'sembako_products_v1';
  static const String _transactionsKey = 'sembako_transactions_v1';

  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxList<StockTransactionModel> transactions =
      <StockTransactionModel>[].obs;

  final RxString searchQuery = ''.obs;
  final RxString selectedCategory = 'Semua'.obs;
  final RxBool filterLowStockOnly = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadInventoryData();
  }

  AuthController? get _authOrNull =>
      Get.isRegistered<AuthController>() ? Get.find<AuthController>() : null;

  bool get isCurrentUserAdmin => _authOrNull?.isAdmin ?? false;

  String get currentActorName {
    final auth = _authOrNull;
    if (auth == null || auth.userName.value.trim().isEmpty) {
      return 'Petugas Gudang';
    }
    return auth.userName.value.trim();
  }

  UserRole get currentActorRole =>
      _authOrNull?.userRole.value ?? UserRole.petugas;

  List<String> get filterCategories => ['Semua', ...ProductModel.categories];

  List<ProductModel> get filteredProducts {
    final q = searchQuery.value.trim().toLowerCase();
    final cat = selectedCategory.value;
    final onlyLow = filterLowStockOnly.value;

    return products.where((item) {
      if (onlyLow && !item.isLowStock) return false;
      if (cat != 'Semua' && item.category != cat) return false;
      if (q.isNotEmpty) {
        final matchName = item.name.toLowerCase().contains(q);
        final matchSku = item.sku.toLowerCase().contains(q);
        final matchCat = item.category.toLowerCase().contains(q);
        if (!matchName && !matchSku && !matchCat) return false;
      }
      return true;
    }).toList();
  }

  List<ProductModel> get lowStockProducts {
    final list = products.where((p) => p.isLowStock).toList();
    list.sort((a, b) => a.stock.compareTo(b.stock));
    return list;
  }

  int get lowStockCount => products.where((p) => p.isLowStock).length;
  int get outOfStockCount => products.where((p) => p.isOutOfStock).length;
  int get totalProductTypes => products.length;
  int get totalStockUnits => products.fold(0, (sum, p) => sum + p.stock);

  int get totalStockInCount => transactions
      .where((t) => t.type == TransactionType.stockIn)
      .fold(0, (sum, t) => sum + t.quantity);

  int get totalStockOutCount => transactions
      .where((t) => t.type == TransactionType.stockOut)
      .fold(0, (sum, t) => sum + t.quantity);

  Map<String, int> get stockSummaryByCategory {
    final summary = <String, int>{};
    for (final cat in ProductModel.categories) {
      summary[cat] = 0;
    }
    for (final item in products) {
      summary[item.category] = (summary[item.category] ?? 0) + item.stock;
    }
    return summary;
  }

  void loadInventoryData() {
    final savedProducts = _box.read<dynamic>(_productsKey);
    final savedTransactions = _box.read<dynamic>(_transactionsKey);

    if (savedProducts is List && savedProducts.isNotEmpty) {
      products.assignAll(
        savedProducts
            .whereType<Map>()
            .map((m) => ProductModel.fromMap(Map<String, dynamic>.from(m)))
            .toList(),
      );
    } else {
      _seedInitialSembakoData();
    }

    if (savedTransactions is List) {
      transactions.assignAll(
        savedTransactions
            .whereType<Map>()
            .map(
              (m) =>
                  StockTransactionModel.fromMap(Map<String, dynamic>.from(m)),
            )
            .toList(),
      );
    }
  }

  void _persistProducts() {
    _box.write(_productsKey, products.map((p) => p.toMap()).toList());
  }

  void _persistTransactions() {
    _box.write(
      _transactionsKey,
      transactions.map((t) => t.toMap()).toList(),
    );
  }

  void _seedInitialSembakoData() {
    final now = DateTime.now();
    final initialProducts = [
      ProductModel(
        id: 'prd-001',
        sku: 'BRS-001',
        name: 'Beras Ramos Premium 25kg',
        category: 'Beras',
        unit: 'Karung',
        stock: 42,
        minStock: 15,
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      ProductModel(
        id: 'prd-002',
        sku: 'MYK-001',
        name: 'Minyak Goreng Sawit 2L (Isi 6)',
        category: 'Minyak Goreng',
        unit: 'Dus',
        stock: 4,
        minStock: 10,
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      ProductModel(
        id: 'prd-003',
        sku: 'GLA-001',
        name: 'Gula Pasir Kristal Putih 50kg',
        category: 'Gula',
        unit: 'Karung',
        stock: 18,
        minStock: 10,
        updatedAt: now.subtract(const Duration(hours: 4)),
      ),
      ProductModel(
        id: 'prd-004',
        sku: 'TPG-001',
        name: 'Tepung Terigu Serbaguna 1kg (Isi 12)',
        category: 'Tepung',
        unit: 'Dus',
        stock: 5,
        minStock: 8,
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),
      ProductModel(
        id: 'prd-005',
        sku: 'TLR-001',
        name: 'Telur Ayam Negeri Segar',
        category: 'Telur',
        unit: 'Peti',
        stock: 14,
        minStock: 10,
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      ProductModel(
        id: 'prd-006',
        sku: 'MIE-001',
        name: 'Mie Instan Goreng (Isi 40)',
        category: 'Mie & Instan',
        unit: 'Dus',
        stock: 30,
        minStock: 12,
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
    ];

    final initialTransactions = [
      StockTransactionModel(
        id: 'trx-seed-1',
        productId: 'prd-001',
        productSku: 'BRS-001',
        productName: 'Beras Ramos Premium 25kg',
        unit: 'Karung',
        type: TransactionType.stockIn,
        quantity: 20,
        stockBefore: 22,
        stockAfter: 42,
        partnerOrTarget: 'UD Pangan Jaya Delanggu',
        notes: 'Pengiriman rutin beras kualitas premium',
        expiryDate: '2027-08-15',
        actorName: 'Admin Koperasi Merah Putih',
        actorRole: UserRole.admin.key,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      StockTransactionModel(
        id: 'trx-seed-2',
        productId: 'prd-002',
        productSku: 'MYK-001',
        productName: 'Minyak Goreng Sawit 2L (Isi 6)',
        unit: 'Dus',
        type: TransactionType.stockOut,
        quantity: 8,
        stockBefore: 12,
        stockAfter: 4,
        partnerOrTarget: 'Toko Sembako Makmur Pasar Baru',
        notes: 'Pesanan grosir mingguan',
        actorName: 'Petugas Gudang Utama',
        actorRole: UserRole.petugas.key,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
    ];

    products.assignAll(initialProducts);
    transactions.assignAll(initialTransactions);
    _persistProducts();
    _persistTransactions();
  }

  /// Membuat kode barang (SKU) otomatis berdasarkan kategori,
  /// contoh: Beras -> BRS-001, Minyak Goreng -> MYK-001, Gula -> GLA-001.
  String generateNextSku(String category, {String? excludeProductId}) {
    final prefix = ProductModel.skuPrefixForCategory(category);
    final pattern = RegExp('^${RegExp.escape(prefix)}[-_]?(\\d+)\$');
    var maxNumber = 0;

    for (final product in products) {
      if (excludeProductId != null && product.id == excludeProductId) {
        continue;
      }
      final match = pattern.firstMatch(product.sku.trim().toUpperCase());
      if (match != null) {
        final numVal = int.tryParse(match.group(1) ?? '');
        if (numVal != null && numVal > maxNumber) {
          maxNumber = numVal;
        }
      }
    }

    var nextNumber = maxNumber + 1;
    while (true) {
      final candidate = '$prefix-${nextNumber.toString().padLeft(3, '0')}';
      final exists = products.any(
        (p) =>
            (excludeProductId == null || p.id != excludeProductId) &&
            p.sku.trim().toUpperCase() == candidate,
      );
      if (!exists) return candidate;
      nextNumber++;
    }
  }

  /// Hanya Admin yang dapat menambah master data barang sembako.
  /// Jika [sku] dikosongkan, kode barang dibuat otomatis berdasarkan [category].
  String? addProduct({
    String sku = '',
    required String name,
    required String category,
    required String unit,
    required int initialStock,
    required int minStock,
    String? photoBase64,
  }) {
    if (!isCurrentUserAdmin) {
      return 'Akses ditolak: Hanya Admin yang dapat menambah master barang.';
    }

    final cleanSku = sku.trim().isEmpty
        ? generateNextSku(category)
        : sku.trim().toUpperCase();
    final cleanName = name.trim();

    if (cleanSku.isEmpty || cleanName.isEmpty) {
      return 'Kode SKU dan nama barang wajib diisi.';
    }
    if (initialStock < 0 || minStock < 0) {
      return 'Stok awal dan stok minimum tidak boleh negatif.';
    }
    final duplicate = products.any(
      (p) => p.sku.toUpperCase() == cleanSku,
    );
    if (duplicate) {
      return 'Kode SKU $cleanSku sudah digunakan barang lain.';
    }

    final now = DateTime.now();
    final newProduct = ProductModel(
      id: 'prd-${now.microsecondsSinceEpoch}',
      sku: cleanSku,
      name: cleanName,
      category: category,
      unit: unit,
      stock: initialStock,
      minStock: minStock,
      photoBase64: photoBase64,
      updatedAt: now,
    );

    products.insert(0, newProduct);
    _persistProducts();

    if (initialStock > 0) {
      transactions.insert(
        0,
        StockTransactionModel(
          id: 'trx-${now.microsecondsSinceEpoch}',
          productId: newProduct.id,
          productSku: newProduct.sku,
          productName: newProduct.name,
          unit: newProduct.unit,
          type: TransactionType.stockIn,
          quantity: initialStock,
          stockBefore: 0,
          stockAfter: initialStock,
          partnerOrTarget: 'Stok Awal Master',
          notes: 'Pendaftaran barang sembako baru',
          photoBase64: photoBase64,
          actorName: currentActorName,
          actorRole: currentActorRole.key,
          createdAt: now,
        ),
      );
      _persistTransactions();
    }

    return null;
  }

  /// Hanya Admin yang dapat mengubah data master barang sembako.
  String? updateProduct({
    required String productId,
    required String sku,
    required String name,
    required String category,
    required String unit,
    required int minStock,
    String? photoBase64,
    bool clearPhoto = false,
  }) {
    if (!isCurrentUserAdmin) {
      return 'Akses ditolak: Hanya Admin yang dapat mengubah data master barang.';
    }

    final idx = products.indexWhere((p) => p.id == productId);
    if (idx == -1) return 'Data barang tidak ditemukan.';

    final cleanSku = sku.trim().isEmpty
        ? generateNextSku(category, excludeProductId: productId)
        : sku.trim().toUpperCase();
    final cleanName = name.trim();
    if (cleanSku.isEmpty || cleanName.isEmpty) {
      return 'Kode SKU dan nama barang wajib diisi.';
    }
    if (minStock < 0) {
      return 'Batas stok minimum tidak boleh negatif.';
    }

    final duplicate = products.any(
      (p) => p.id != productId && p.sku.toUpperCase() == cleanSku,
    );
    if (duplicate) {
      return 'Kode SKU $cleanSku sudah digunakan barang lain.';
    }

    products[idx] = products[idx].copyWith(
      sku: cleanSku,
      name: cleanName,
      category: category,
      unit: unit,
      minStock: minStock,
      photoBase64: photoBase64,
      clearPhoto: clearPhoto,
      updatedAt: DateTime.now(),
    );
    _persistProducts();
    return null;
  }

  /// Admin maupun Karyawan dapat memperbarui foto fisik barang menggunakan kamera.
  String? updateProductPhoto({
    required String productId,
    required String? photoBase64,
  }) {
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx == -1) return 'Barang tidak ditemukan.';

    products[idx] = products[idx].copyWith(
      photoBase64: photoBase64,
      clearPhoto: photoBase64 == null || photoBase64.isEmpty,
      updatedAt: DateTime.now(),
    );
    _persistProducts();
    return null;
  }

  /// Hanya Admin yang dapat menghapus master barang.
  String? deleteProduct(String productId) {
    if (!isCurrentUserAdmin) {
      return 'Akses ditolak: Petugas Gudang tidak memiliki izin menghapus data master.';
    }
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx == -1) return 'Barang tidak ditemukan.';

    products.removeAt(idx);
    _persistProducts();
    return null;
  }

  /// Admin maupun Karyawan dapat mencatat transaksi Stok Masuk & Stok Keluar.
  TransactionResult recordStockTransaction({
    required String productId,
    required TransactionType type,
    required int quantity,
    required String partnerOrTarget,
    String notes = '',
    String? expiryDate,
    String? photoBase64,
    bool applyPhotoToProduct = true,
  }) {
    if (quantity <= 0) {
      return const TransactionResult(
        success: false,
        message: 'Jumlah barang harus lebih dari 0.',
      );
    }

    final idx = products.indexWhere((p) => p.id == productId);
    if (idx == -1) {
      return const TransactionResult(
        success: false,
        message: 'Barang sembako tidak ditemukan.',
      );
    }

    final current = products[idx];
    if (type == TransactionType.stockOut && quantity > current.stock) {
      return TransactionResult(
        success: false,
        message:
            'Stok tidak mencukupi! Sisa ${current.name} hanya ${current.stock} ${current.unit}.',
      );
    }

    final stockBefore = current.stock;
    final stockAfter = type == TransactionType.stockIn
        ? stockBefore + quantity
        : stockBefore - quantity;
    final now = DateTime.now();

    final shouldAttachPhoto = applyPhotoToProduct &&
        photoBase64 != null &&
        photoBase64.trim().isNotEmpty &&
        (!current.hasPhoto || type == TransactionType.stockIn);

    final updated = current.copyWith(
      stock: stockAfter,
      photoBase64: shouldAttachPhoto ? photoBase64 : null,
      updatedAt: now,
    );

    products[idx] = updated;
    _persistProducts();

    final trx = StockTransactionModel(
      id: 'trx-${now.microsecondsSinceEpoch}',
      productId: updated.id,
      productSku: updated.sku,
      productName: updated.name,
      unit: updated.unit,
      type: type,
      quantity: quantity,
      stockBefore: stockBefore,
      stockAfter: stockAfter,
      partnerOrTarget: partnerOrTarget.trim().isEmpty
          ? (type == TransactionType.stockIn
              ? 'Supplier Gudang'
              : 'Pengeluaran Gudang')
          : partnerOrTarget.trim(),
      notes: notes.trim(),
      expiryDate:
          (expiryDate != null && expiryDate.trim().isNotEmpty)
              ? expiryDate.trim()
              : null,
      photoBase64: photoBase64,
      actorName: currentActorName,
      actorRole: currentActorRole.key,
      createdAt: now,
    );

    transactions.insert(0, trx);
    _persistTransactions();

    final triggeredLow = updated.isLowStock;

    return TransactionResult(
      success: true,
      message:
          '${type.label} $quantity ${updated.unit} ${updated.name} berhasil dicatat.',
      triggeredLowStock: triggeredLow,
      updatedProduct: updated,
    );
  }

  String? resetToSampleSembako() {
    if (!isCurrentUserAdmin) {
      return 'Hanya Admin yang dapat mereset data contoh gudang.';
    }
    _seedInitialSembakoData();
    return null;
  }
}
