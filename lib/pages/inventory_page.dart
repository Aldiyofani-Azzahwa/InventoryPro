import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/routes/app_routes.dart';
import '../app/themes/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../controllers/inventory_controller.dart';
import '../models/product_model.dart';
import '../models/stock_transaction_model.dart';
import '../services/camera_service.dart';
import '../widgets/kopdes_illustration.dart';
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
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: AppColors.danger),
            SizedBox(width: 8),
            Text('Hapus Master Barang?'),
          ],
        ),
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
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.borderStrong,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.warningSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.notifications_active_outlined,
                            color: AppColors.warning,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Peringatan Stok Menipis (${lowList.length})',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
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
                    const Divider(height: 18, color: AppColors.border),
                    if (lowList.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 42,
                                color: AppColors.success,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Semua stok barang berada di atas batas minimum.',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            ],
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
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: item.isOutOfStock
                                      ? AppColors.primaryRedBorder
                                      : AppColors.warning.withValues(
                                          alpha: 0.35,
                                        ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: item.isOutOfStock
                                          ? AppColors.dangerSoft
                                          : AppColors.warningSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      item.isOutOfStock
                                          ? Icons.error_outline
                                          : Icons.warning_amber_rounded,
                                      color: item.isOutOfStock
                                          ? AppColors.danger
                                          : AppColors.warning,
                                      size: 20,
                                    ),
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
                                        const SizedBox(height: 2),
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
                                        horizontal: 12,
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
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: AppColors.softHeaderGradient,
            ),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.storefront_rounded, size: 20),
              ),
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
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  role.shortLabel.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primaryRed,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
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
                          color: AppColors.warmGold,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.2),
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
            constraints: const BoxConstraints(maxWidth: 980),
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
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
            border: const Border(top: BorderSide(color: AppColors.border)),
          ),
          child: BottomNavigationBar(
            currentIndex: safeTab,
            onTap: (idx) => setState(() => _activeTabIndex = idx),
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.warehouse_outlined),
                activeIcon: Icon(Icons.warehouse_rounded),
                label: 'Stok Barang',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.swap_vert_circle_outlined),
                activeIcon: Icon(Icons.swap_vert_circle_rounded),
                label: 'Masuk / Keluar',
              ),
              if (isAdmin)
                const BottomNavigationBarItem(
                  icon: Icon(Icons.analytics_outlined),
                  activeIcon: Icon(Icons.analytics_rounded),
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
            icon: const Icon(Icons.add_rounded),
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
      final totalTypes = _inventoryController.totalProductTypes;
      final totalUnits = _inventoryController.totalStockUnits;

      return CustomScrollView(
        slivers: [
          // Kartu Hero Kopdes dengan Ilustrasi Warga Jalan ke Kopdes & Ringkasan Cepat
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppColors.cardShadow,
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    KopdesIllustrationBanner(
                      height: 132,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(17),
                      ),
                      badgeText: 'Gudang Aktif',
                      headline:
                          'Halo, ${userName.isEmpty ? roleLabel : userName}!',
                      subtitle:
                          '$roleLabel • Pelayanan sembako desa siap dipantau hari ini.',
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _QuickMetricPill(
                                  icon: Icons.inventory_2_outlined,
                                  label: 'Jenis Barang',
                                  value: '$totalTypes',
                                  color: AppColors.primaryRed,
                                  softBg: AppColors.primaryRedSoft,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _QuickMetricPill(
                                  icon: Icons.layers_outlined,
                                  label: 'Total Unit',
                                  value: '$totalUnits',
                                  color: AppColors.info,
                                  softBg: AppColors.infoSoft,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _QuickMetricPill(
                                  icon: Icons.warning_amber_rounded,
                                  label: 'Stok Menipis',
                                  value: '$lowCount',
                                  color: lowCount > 0
                                      ? AppColors.warning
                                      : AppColors.success,
                                  softBg: lowCount > 0
                                      ? AppColors.warningSoft
                                      : AppColors.successSoft,
                                ),
                              ),
                            ],
                          ),
                          if (isAdmin) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Akses penuh Admin: master barang, kode otomatis & kelola petugas.',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  onPressed: () => Get.toNamed(AppRoutes.users),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primaryRed,
                                    side: const BorderSide(
                                      color: AppColors.primaryRedBorder,
                                    ),
                                    backgroundColor: AppColors.primaryRedSoft,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 8,
                                    ),
                                    minimumSize: Size.zero,
                                  ),
                                  icon: const Icon(
                                    Icons.group_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Kelola Pengguna',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Banner Peringatan Stok Menipis
          if (lowCount > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.warningSoft,
                        AppColors.warningSoft.withValues(alpha: 0.65),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.warning,
                          size: 18,
                        ),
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
                          backgroundColor: Colors.white.withValues(alpha: 0.8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          onlyLow ? 'Tampilkan Semua' : 'Filter Menipis',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Pencarian & Filter Kategori
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) =>
                          _inventoryController.searchQuery.value = v,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13.5,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            'Cari beras, minyak, gula, atau kode (BRS-001)...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.primaryRed,
                          size: 21,
                        ),
                        suffixIcon:
                            _inventoryController.searchQuery.value.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  _inventoryController.searchQuery.value = '';
                                },
                                icon: const Icon(
                                  Icons.clear_rounded,
                                  color: AppColors.textMuted,
                                  size: 18,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: _inventoryController.filterCategories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final cat = _inventoryController.filterCategories[idx];
                      final active = selectedCat == cat;
                      final style = cat == 'Semua'
                          ? const CategoryVisualStyle(
                              icon: Icons.apps_rounded,
                              color: AppColors.primaryRed,
                              softBg: AppColors.primaryRedSoft,
                            )
                          : CategoryVisualStyle.of(cat);

                      return InkWell(
                        onTap: () =>
                            _inventoryController.selectedCategory.value = cat,
                        borderRadius: BorderRadius.circular(999),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primaryRed
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: active
                                  ? AppColors.primaryRed
                                  : AppColors.border,
                            ),
                            boxShadow: active
                                ? [
                                    BoxShadow(
                                      color: AppColors.primaryRed.withValues(
                                        alpha: 0.25,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : const [],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                style.icon,
                                size: 15,
                                color: active ? Colors.white : style.color,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                cat,
                                style: TextStyle(
                                  color: active
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),

          // Daftar Produk Sembako
          if (items.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 46,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Tidak ada barang yang cocok dengan pencarian.',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
              sliver: SliverList.builder(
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

class _QuickMetricPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color softBg;

  const _QuickMetricPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.softBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: softBg.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
    final catStyle = CategoryVisualStyle.of(item.category);
    final statusColor = item.isOutOfStock
        ? AppColors.danger
        : (item.isLowStock ? AppColors.warning : AppColors.success);
    final statusBg = item.isOutOfStock
        ? AppColors.dangerSoft
        : (item.isLowStock ? AppColors.warningSoft : AppColors.successSoft);
    final statusText = item.isOutOfStock
        ? 'HABIS'
        : (item.isLowStock ? 'STOK MENIPIS' : 'AMAN');

    final double healthRatio = item.minStock <= 0
        ? (item.stock > 0 ? 1.0 : 0.0)
        : (item.stock / (item.minStock * 2.0)).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
        border: Border.all(
          color: item.isOutOfStock
              ? AppColors.primaryRedBorder
              : (item.isLowStock
                  ? AppColors.warning.withValues(alpha: 0.42)
                  : AppColors.border),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Aksen garis status di sisi kiri kartu
            Container(width: 4.5, color: statusColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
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
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: catStyle.softBg.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: catStyle.color.withValues(alpha: 0.25),
                              ),
                            ),
                            child: bytes != null
                                ? Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(11),
                                        child: Image.memory(
                                          bytes,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Positioned(
                                        right: 4,
                                        bottom: 4,
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.55,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.zoom_in_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        catStyle.icon,
                                        color: catStyle.color,
                                        size: 24,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '+ Foto',
                                        style: TextStyle(
                                          color: catStyle.color,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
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
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: catStyle.softBg,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          catStyle.icon,
                                          size: 12,
                                          color: catStyle.color,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${item.sku} • ${item.category}',
                                          style: TextStyle(
                                            color: catStyle.color,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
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
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: healthRatio,
                                        minHeight: 5,
                                        backgroundColor: AppColors.surfaceMuted,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Min: ${item.minStock}',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                '${item.stock}',
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 21,
                                  height: 1.05,
                                ),
                              ),
                              Text(
                                item.unit,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    const Divider(color: AppColors.border, height: 1),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _MiniActionBtn(
                                label: '+ Masuk',
                                icon: Icons.add_rounded,
                                color: AppColors.success,
                                bg: AppColors.successSoft,
                                onTap: onStockIn,
                              ),
                              _MiniActionBtn(
                                label: '- Keluar',
                                icon: Icons.remove_rounded,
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
                                  Icons.delete_outline_rounded,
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
              ),
            ),
          ],
        ),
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
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
