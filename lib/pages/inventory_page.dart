// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/inventory_controller.dart';
import '../models/product_model.dart';
import '../models/stock_transaction_model.dart';
import '../services/camera_service.dart';
import '../widgets/photo_picker_box.dart';
import '../widgets/product_form_dialog.dart';
import '../widgets/report_tab_view.dart';
import '../widgets/stock_transaction_dialog.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final AuthController _authController = Get.find<AuthController>();
  final InventoryController _inventoryController =
      Get.find<InventoryController>();
  final CameraService _cameraService = CameraService();
  final TextEditingController _searchController = TextEditingController();

  int _activeTabIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _quickCaptureProductPhoto(ProductModel item) async {
    try {
      final base64 = await _cameraService.showSourceSelectorAndCapture(context);
      if (!mounted || base64 == null) return;
      final err = _inventoryController.updateProductPhoto(
        productId: item.id,
        photoBase64: base64,
      );
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: Colors.red.shade700, content: Text(err)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green.shade700,
            content: Text('Foto ${item.name} berhasil disimpan.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(
            'Gagal mengambil foto: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  void _confirmDeleteProduct(ProductModel item) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF111827),
        title: const Text(
          'Hapus Master Barang?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Hapus "${item.name}" (${item.sku}) dari daftar barang gudang?',
          style: const TextStyle(color: Color(0xFFCBD5E1)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final err = _inventoryController.deleteProduct(item.id);
              Navigator.of(dialogCtx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor:
                      err == null ? Colors.green.shade700 : Colors.red.shade700,
                  content: Text(err ?? 'Barang ${item.name} telah dihapus.'),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showLowStockNotificationsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF111827),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Obx(() {
                final lowList = _inventoryController.lowStockProducts;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Notifikasi Stok Menipis (${lowList.length})',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                          icon: const Icon(
                            Icons.close,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (lowList.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'Semua stok sembako berada di atas batas minimum.',
                            style: TextStyle(color: Color(0xFF94A3B8)),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: lowList.length,
                          itemBuilder: (_, idx) {
                            final item = lowList[idx];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E293B),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: item.isOutOfStock
                                      ? Colors.redAccent
                                      : const Color(0xFFF59E0B)
                                          .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    item.isOutOfStock
                                        ? Icons.error_outline
                                        : Icons.warning_amber_rounded,
                                    color: item.isOutOfStock
                                        ? const Color(0xFFF87171)
                                        : const Color(0xFFFBBF24),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${item.name} (${item.sku})',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        Text(
                                          'Sisa: ${item.stock} ${item.unit}  •  Min: ${item.minStock} ${item.unit}',
                                          style: const TextStyle(
                                            color: Color(0xFFCBD5E1),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.of(sheetCtx).pop();
                                      showStockTransactionDialog(
                                        context,
                                        preselectedProduct: item,
                                        initialType: TransactionType.stockIn,
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF10B981),
                                      foregroundColor: Colors.black,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                    ),
                                    child: const Text(
                                      '+ Masuk',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              }),
            ),
          ),
        );
      },
    );
  }

  void _showSessionProfileDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF111827),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Profil & Sesi Pengguna',
          style: TextStyle(color: Colors.white, fontSize: 17),
        ),
        content: Obx(() {
          final role = _authController.userRole.value;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProfileRow(
                label: 'Nama',
                value: _authController.userName.value.isEmpty
                    ? role.label
                    : _authController.userName.value,
              ),
              _ProfileRow(
                label: 'Email',
                value: _authController.userEmail.value,
              ),
              _ProfileRow(label: 'Peran (Role)', value: role.label),
              _ProfileRow(label: 'Hak Akses', value: role.description),
              _ProfileRow(
                label: 'Token (SecureStorage)',
                value: _authController.token.value.isEmpty
                    ? '-'
                    : _authController.token.value,
              ),
            ],
          );
        }),
        actions: [
          if (_authController.isAdmin)
            TextButton(
              onPressed: () {
                _inventoryController.resetToSampleSembako();
                Navigator.of(dialogCtx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: Colors.green.shade700,
                    content: const Text(
                      'Data contoh Gudang Sembako berhasil dipulihkan.',
                    ),
                  ),
                );
              },
              child: const Text(
                'Reset Data Contoh',
                style: TextStyle(color: Color(0xFFF59E0B)),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              _authController.logout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isAdmin = _authController.isAdmin;
      final role = _authController.userRole.value;
      final lowCount = _inventoryController.lowStockCount;

      final maxTabIndex = isAdmin ? 2 : 1;
      final safeTab =
          _activeTabIndex > maxTabIndex ? 0 : _activeTabIndex;

      return Scaffold(
        backgroundColor: const Color(0xFF090D16),
        appBar: AppBar(
          backgroundColor: const Color(0xFF111827),
          foregroundColor: Colors.white,
          elevation: 0,
          title: Row(
            children: [
              const Icon(
                Icons.inventory_2_rounded,
                color: Color(0xFF06B6D4),
                size: 24,
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text(
                  'Gudang Sembako',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isAdmin
                      ? const Color(0xFF06B6D4).withValues(alpha: 0.2)
                      : const Color(0xFFF59E0B).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isAdmin
                        ? const Color(0xFF06B6D4)
                        : const Color(0xFFF59E0B),
                  ),
                ),
                child: Text(
                  role.shortLabel.toUpperCase(),
                  style: TextStyle(
                    color: isAdmin
                        ? const Color(0xFF22D3EE)
                        : const Color(0xFFFBBF24),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Notifikasi Stok Menipis',
              onPressed: _showLowStockNotificationsSheet,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    lowCount > 0
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: lowCount > 0
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFCBD5E1),
                  ),
                  if (lowCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$lowCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Profil & Sesi',
              onPressed: _showSessionProfileDialog,
              icon: const Icon(
                Icons.account_circle_outlined,
                color: Color(0xFF22D3EE),
              ),
            ),
            IconButton(
              tooltip: 'Logout',
              onPressed: _authController.logout,
              icon: const Icon(Icons.logout, color: Color(0xFFF87171)),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: IndexedStack(
              index: safeTab,
              children: [
                _buildStockDashboardTab(isAdmin: isAdmin, lowCount: lowCount),
                const TransactionHistoryView(),
                if (isAdmin) const SummaryReportTabView(),
              ],
            ),
          ),
        ),
        floatingActionButton: _buildFloatingActions(
          isAdmin: isAdmin,
          currentTab: safeTab,
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: safeTab,
          onTap: (idx) => setState(() => _activeTabIndex = idx),
          backgroundColor: const Color(0xFF111827),
          selectedItemColor: const Color(0xFF22D3EE),
          unselectedItemColor: const Color(0xFF64748B),
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.warehouse_outlined),
              label: 'Stok Sembako',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.swap_vert_circle_outlined),
              label: 'Stok Masuk/Keluar',
            ),
            if (isAdmin)
              const BottomNavigationBarItem(
                icon: Icon(Icons.analytics_outlined),
                label: 'Laporan Ringkas',
              ),
          ],
        ),
      );
    });
  }

  Widget? _buildFloatingActions({
    required bool isAdmin,
    required int currentTab,
  }) {
    if (currentTab == 2) return null;

    if (currentTab == 0 && isAdmin) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'fab_mutasi',
            onPressed: () => showStockTransactionDialog(context),
            backgroundColor: const Color(0xFF10B981),
            foregroundColor: Colors.black,
            icon: const Icon(Icons.swap_vert_rounded),
            label: const Text(
              'Masuk/Keluar',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 10),
          FloatingActionButton.extended(
            heroTag: 'fab_tambah_master',
            onPressed: () => showProductFormDialog(context),
            backgroundColor: const Color(0xFF2563EB),
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text(
              'Barang Baru',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
    }

    return FloatingActionButton.extended(
      heroTag: 'fab_catat_stok',
      onPressed: () => showStockTransactionDialog(context),
      backgroundColor: const Color(0xFF10B981),
      foregroundColor: Colors.black,
      icon: const Icon(Icons.add_a_photo_outlined),
      label: const Text(
        'Catat Masuk / Keluar',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _buildStockDashboardTab({
    required bool isAdmin,
    required int lowCount,
  }) {
    return Obx(() {
      final items = _inventoryController.filteredProducts;
      final onlyLow = _inventoryController.filterLowStockOnly.value;
      final selectedCat = _inventoryController.selectedCategory.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lowCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF78350F).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFFBBF24),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$lowCount barang sembako stoknya menipis / di bawah batas minimum!',
                        style: const TextStyle(
                          color: Color(0xFFFEF3C7),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _inventoryController.filterLowStockOnly.value =
                            !onlyLow;
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFBBF24),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        onlyLow ? 'Tampilkan Semua' : 'Filter Menipis',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => _inventoryController.searchQuery.value = v,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Cari beras, minyak, gula, atau kode SKU...',
                hintStyle: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 13,
                ),
                filled: true,
                fillColor: const Color(0xFF111827),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFF06B6D4),
                  size: 20,
                ),
                suffixIcon: _inventoryController.searchQuery.value.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          _inventoryController.searchQuery.value = '';
                        },
                        icon: const Icon(
                          Icons.clear,
                          color: Color(0xFF94A3B8),
                          size: 18,
                        ),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF1E293B)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF1E293B)),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _inventoryController.filterCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final cat = _inventoryController.filterCategories[idx];
                final active = selectedCat == cat;
                return InkWell(
                  onTap: () =>
                      _inventoryController.selectedCategory.value = cat,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFF06B6D4).withValues(alpha: 0.2)
                          : const Color(0xFF111827),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: active
                            ? const Color(0xFF06B6D4)
                            : const Color(0xFF1E293B),
                      ),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        color: active ? Colors.white : const Color(0xFF94A3B8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text(
                      'Tidak ada barang sembako yang cocok dengan pencarian.',
                      style: TextStyle(color: Color(0xFF94A3B8)),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _SembakoProductCard(
                        item: item,
                        isAdmin: isAdmin,
                        onStockIn: () => showStockTransactionDialog(
                          context,
                          preselectedProduct: item,
                          initialType: TransactionType.stockIn,
                        ),
                        onStockOut: () => showStockTransactionDialog(
                          context,
                          preselectedProduct: item,
                          initialType: TransactionType.stockOut,
                        ),
                        onCapturePhoto: () => _quickCaptureProductPhoto(item),
                        onEdit: () => showProductFormDialog(
                          context,
                          existingProduct: item,
                        ),
                        onDelete: () => _confirmDeleteProduct(item),
                      );
                    },
                  ),
          ),
        ],
      );
    });
  }
}

class _SembakoProductCard extends StatelessWidget {
  final ProductModel item;
  final bool isAdmin;
  final VoidCallback onStockIn;
  final VoidCallback onStockOut;
  final VoidCallback onCapturePhoto;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SembakoProductCard({
    required this.item,
    required this.isAdmin,
    required this.onStockIn,
    required this.onStockOut,
    required this.onCapturePhoto,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = item.photoBytes;
    final statusColor = item.isOutOfStock
        ? const Color(0xFFEF4444)
        : (item.isLowStock
            ? const Color(0xFFF59E0B)
            : const Color(0xFF10B981));
    final statusText = item.isOutOfStock
        ? 'HABIS'
        : (item.isLowStock ? 'STOK MENIPIS' : 'AMAN');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isLowStock
              ? statusColor.withValues(alpha: 0.55)
              : const Color(0xFF1E293B),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: bytes != null
                    ? () => showPhotoPreviewDialog(
                          context,
                          title: '${item.name} (${item.sku})',
                          bytes: bytes,
                        )
                    : onCapturePhoto,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: bytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.memory(bytes, fit: BoxFit.cover),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              color: Color(0xFF06B6D4),
                              size: 22,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Foto',
                              style: TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${item.sku} • ${item.category}',
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Batas minimum: ${item.minStock} ${item.unit}',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${item.stock}',
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                  Text(
                    item.unit,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: Color(0xFF1E293B), height: 1),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MiniActionBtn(
                    label: '+ Masuk',
                    icon: Icons.add,
                    color: const Color(0xFF10B981),
                    onTap: onStockIn,
                  ),
                  const SizedBox(width: 6),
                  _MiniActionBtn(
                    label: '- Keluar',
                    icon: Icons.remove,
                    color: const Color(0xFFF59E0B),
                    onTap: onStockOut,
                  ),
                  const SizedBox(width: 6),
                  _MiniActionBtn(
                    label: 'Kamera',
                    icon: Icons.camera_alt_outlined,
                    color: const Color(0xFF06B6D4),
                    onTap: onCapturePhoto,
                  ),
                ],
              ),
              if (isAdmin)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit Barang',
                      onPressed: onEdit,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus Barang',
                      onPressed: onDelete,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Color(0xFFF87171),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MiniActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: color),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
          ),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
