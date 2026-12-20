import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/routes/app_routes.dart';
import '../app/themes/app_theme.dart';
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
          SnackBar(backgroundColor: AppColors.danger, content: Text(err)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Foto ${item.name} berhasil disimpan.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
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
        title: const Text('Hapus Master Barang?'),
        content: Text(
          'Hapus "${item.name}" (${item.sku}) dari daftar barang gudang?',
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
                  backgroundColor: err == null
                      ? AppColors.success
                      : AppColors.danger,
                  content: Text(err ?? 'Barang ${item.name} telah dihapus.'),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showLowStockNotificationsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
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
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Peringatan Stok Menipis (${lowList.length})',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppColors.border),
                    if (lowList.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'Semua stok barang berada di atas batas minimum.',
                            style: TextStyle(color: AppColors.textMuted),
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
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: item.isOutOfStock
                                      ? AppColors.primaryRedBorder
                                      : AppColors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    item.isOutOfStock
                                        ? Icons.error_outline
                                        : Icons.warning_amber_rounded,
                                    color: item.isOutOfStock
                                        ? AppColors.danger
                                        : AppColors.warning,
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
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        Text(
                                          'Sisa: ${item.stock} ${item.unit} • Min: ${item.minStock} ${item.unit}',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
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
                                      backgroundColor: AppColors.success,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      minimumSize: Size.zero,
                                    ),
                                    child: const Text(
                                      '+ Masuk',
                                      style: TextStyle(fontSize: 12),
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

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isAdmin = _authController.isAdmin;
      final role = _authController.userRole.value;
      final lowCount = _inventoryController.lowStockCount;

      final maxTabIndex = isAdmin ? 2 : 1;
      final safeTab = _activeTabIndex > maxTabIndex ? 0 : _activeTabIndex;

      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Row(
            children: [
              const Icon(Icons.inventory_2_rounded, size: 22),
              const SizedBox(width: 10),
              const Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'InventoryPro',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Koperasi Desa Merah Putih',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFFFEE2E2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  role.shortLabel.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primaryRed,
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
                          color: AppColors.warning,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                        child: Text(
                          '$lowCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (isAdmin)
              IconButton(
                tooltip: 'Manajemen Pengguna',
                onPressed: () => Get.toNamed(AppRoutes.users),
                icon: const Icon(Icons.group_outlined),
              ),
            IconButton(
              tooltip: 'Profil Pengguna',
              onPressed: () => Get.toNamed(AppRoutes.profile),
              icon: const Icon(Icons.account_circle_outlined),
            ),
            IconButton(
              tooltip: 'Logout',
              onPressed: _authController.logout,
              icon: const Icon(Icons.logout_rounded),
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
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: BottomNavigationBar(
            currentIndex: safeTab,
            onTap: (idx) => setState(() => _activeTabIndex = idx),
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.warehouse_outlined),
                label: 'Stok Barang',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.swap_vert_circle_outlined),
                label: 'Masuk / Keluar',
              ),
              if (isAdmin)
                const BottomNavigationBarItem(
                  icon: Icon(Icons.analytics_outlined),
                  label: 'Laporan Ringkas',
                ),
            ],
          ),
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
            backgroundColor: AppColors.success,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.swap_vert_rounded),
            label: const Text(
              'Masuk/Keluar',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          FloatingActionButton.extended(
            heroTag: 'fab_tambah_master',
            onPressed: () => showProductFormDialog(context),
            backgroundColor: AppColors.primaryRed,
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
      backgroundColor: AppColors.primaryRed,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add_a_photo_outlined),
      label: const Text(
        'Catat Masuk / Keluar',
        style: TextStyle(fontWeight: FontWeight.w700),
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
      final userName = _authController.userName.value;
      final roleLabel = _authController.userRole.value.label;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kartu identitas sesi & akses cepat berbasis role
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryRedSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isAdmin
                          ? Icons.admin_panel_settings_outlined
                          : Icons.badge_outlined,
                      color: AppColors.primaryRed,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName.isEmpty ? roleLabel : userName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        Text(
                          '$roleLabel • ${_inventoryController.totalProductTypes} barang (${_inventoryController.totalStockUnits} unit)',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isAdmin)
                    OutlinedButton.icon(
                      onPressed: () => Get.toNamed(AppRoutes.users),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryRed,
                        side: const BorderSide(
                          color: AppColors.primaryRedBorder,
                        ),
                        backgroundColor: AppColors.primaryRedSoft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.group_outlined, size: 16),
                      label: const Text(
                        'Kelola Pengguna',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (lowCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.warning,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$lowCount barang stoknya menipis / di bawah batas minimum.',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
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
                        foregroundColor: AppColors.warning,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        onlyLow ? 'Tampilkan Semua' : 'Filter Menipis',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => _inventoryController.searchQuery.value = v,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
              ),
              decoration: InputDecoration(
                hintText: 'Cari beras, minyak, gula, atau kode barang...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textMuted,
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
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                      )
                    : null,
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
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: active ? AppColors.primaryRed : AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: active
                            ? AppColors.primaryRed
                            : AppColors.borderStrong,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        color: active ? Colors.white : AppColors.textSecondary,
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
                      'Tidak ada barang yang cocok dengan pencarian.',
                      style: TextStyle(color: AppColors.textMuted),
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
        ? AppColors.danger
        : (item.isLowStock ? AppColors.warning : AppColors.success);
    final statusBg = item.isOutOfStock
        ? AppColors.dangerSoft
        : (item.isLowStock ? AppColors.warningSoft : AppColors.successSoft);
    final statusText = item.isOutOfStock
        ? 'HABIS'
        : (item.isLowStock ? 'STOK MENIPIS' : 'AMAN');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.isOutOfStock
              ? AppColors.primaryRedBorder
              : (item.isLowStock
                  ? AppColors.warning.withValues(alpha: 0.45)
                  : AppColors.border),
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
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: bytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.memory(bytes, fit: BoxFit.cover),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              color: AppColors.primaryRed,
                              size: 20,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Foto',
                              style: TextStyle(
                                color: AppColors.textMuted,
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
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${item.sku} • ${item.category}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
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
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Batas minimum: ${item.minStock} ${item.unit}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${item.stock}',
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                    ),
                  ),
                  Text(
                    item.unit,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MiniActionBtn(
                      label: '+ Masuk',
                      icon: Icons.add,
                      color: AppColors.success,
                      bg: AppColors.successSoft,
                      onTap: onStockIn,
                    ),
                    _MiniActionBtn(
                      label: '- Keluar',
                      icon: Icons.remove,
                      color: AppColors.warning,
                      bg: AppColors.warningSoft,
                      onTap: onStockOut,
                    ),
                    _MiniActionBtn(
                      label: 'Kamera',
                      icon: Icons.camera_alt_outlined,
                      color: AppColors.primaryRed,
                      bg: AppColors.primaryRedSoft,
                      onTap: onCapturePhoto,
                    ),
                  ],
                ),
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
                        color: AppColors.textSecondary,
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
                        color: AppColors.danger,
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
  final Color bg;
  final VoidCallback onTap;

  const _MiniActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: color),
            const SizedBox(width: 4),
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
