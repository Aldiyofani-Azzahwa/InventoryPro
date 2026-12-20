import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/themes/app_theme.dart';
import '../controllers/inventory_controller.dart';
import '../models/stock_transaction_model.dart';
import 'photo_picker_box.dart';
import 'stock_transaction_dialog.dart';

class TransactionHistoryView extends StatefulWidget {
  const TransactionHistoryView({super.key});

  @override
  State<TransactionHistoryView> createState() => _TransactionHistoryViewState();
}

class _TransactionHistoryViewState extends State<TransactionHistoryView> {
  String _filterType = 'all';

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y • $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<InventoryController>();

    return Obx(() {
      final all = controller.transactions;
      final filtered = all.where((t) {
        if (_filterType == 'in') return t.type == TransactionType.stockIn;
        if (_filterType == 'out') return t.type == TransactionType.stockOut;
        return true;
      }).toList();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                _FilterChipBtn(
                  label: 'Semua (${all.length})',
                  active: _filterType == 'all',
                  color: AppColors.primaryRed,
                  onTap: () => setState(() => _filterType = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterChipBtn(
                  label: 'Masuk',
                  active: _filterType == 'in',
                  color: AppColors.success,
                  onTap: () => setState(() => _filterType = 'in'),
                ),
                const SizedBox(width: 8),
                _FilterChipBtn(
                  label: 'Keluar',
                  active: _filterType == 'out',
                  color: AppColors.warning,
                  onTap: () => setState(() => _filterType = 'out'),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada riwayat mutasi stok pada filter ini.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final trx = filtered[index];
                      final isIn = trx.type == TransactionType.stockIn;
                      final badgeColor = isIn
                          ? AppColors.success
                          : AppColors.warning;
                      final badgeBg = isIn
                          ? AppColors.successSoft
                          : AppColors.warningSoft;
                      final photoBytes = trx.photoBytes;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isIn
                                        ? '+${trx.quantity} ${trx.unit} (MASUK)'
                                        : '-${trx.quantity} ${trx.unit} (KELUAR)',
                                    style: TextStyle(
                                      color: badgeColor,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _formatDateTime(trx.createdAt),
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${trx.productName} (${trx.productSku})',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${isIn ? 'Supplier' : 'Tujuan'}: ${trx.partnerOrTarget} • Stok: ${trx.stockBefore} → ${trx.stockAfter} ${trx.unit}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                            if (trx.expiryDate != null &&
                                trx.expiryDate!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  'Kedaluwarsa Batch: ${trx.expiryDate}',
                                  style: const TextStyle(
                                    color: AppColors.info,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            if (trx.notes.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  'Catatan: ${trx.notes}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            const Divider(height: 1, color: AppColors.border),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  trx.actorRole == 'admin'
                                      ? Icons.admin_panel_settings_outlined
                                      : Icons.badge_outlined,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'Oleh: ${trx.actorName} (${trx.actorRole.toUpperCase()})',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                                if (photoBytes != null)
                                  TextButton.icon(
                                    onPressed: () => showPhotoPreviewDialog(
                                      context,
                                      title:
                                          'Bukti Foto • ${trx.productName} (${trx.type.label})',
                                      bytes: photoBytes,
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.primaryRed,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: const Icon(
                                      Icons.photo_camera_outlined,
                                      size: 15,
                                    ),
                                    label: const Text(
                                      'Lihat Foto Bukti',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    });
  }
}

class SummaryReportTabView extends StatelessWidget {
  const SummaryReportTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<InventoryController>();

    return Obx(() {
      final lowItems = controller.lowStockProducts;
      final byCat = controller.stockSummaryByCategory;
      final totalUnits = controller.totalStockUnits;
      final photosCount = controller.products.where((p) => p.hasPhoto).length;

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Laporan Ringkas Gudang',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Rekapitulasi persediaan Koperasi Desa Merah Putih, mutasi masuk/keluar, dan daftar prioritas restock.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 640 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.7,
              children: [
                _StatCard(
                  title: 'Jenis Barang',
                  value: '${controller.totalProductTypes} Item',
                  subtitle: '$photosCount item berfoto',
                  color: AppColors.primaryRed,
                  icon: Icons.inventory_2_outlined,
                ),
                _StatCard(
                  title: 'Total Unit Stok',
                  value: '$totalUnits',
                  subtitle: 'Akumulasi seluruh satuan',
                  color: AppColors.info,
                  icon: Icons.warehouse_outlined,
                ),
                _StatCard(
                  title: 'Total Stok Masuk',
                  value: '+${controller.totalStockInCount}',
                  subtitle: 'Unit diterima gudang',
                  color: AppColors.success,
                  icon: Icons.south_west_rounded,
                ),
                _StatCard(
                  title: 'Total Stok Keluar',
                  value: '-${controller.totalStockOutCount}',
                  subtitle: '${controller.lowStockCount} item menipis',
                  color: AppColors.warning,
                  icon: Icons.north_east_rounded,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: lowItems.isEmpty
                      ? AppColors.border
                      : AppColors.warning.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        lowItems.isEmpty
                            ? Icons.check_circle_outline
                            : Icons.warning_amber_rounded,
                        color: lowItems.isEmpty
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lowItems.isEmpty
                              ? 'Semua Stok Barang Aman'
                              : 'Prioritas Restock (${lowItems.length} Barang Menipis)',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (lowItems.isEmpty)
                    const Text(
                      'Tidak ada barang yang berada di bawah batas minimum.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    )
                  else
                    ...lowItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      'Sisa: ${item.stock} ${item.unit} • Minimum: ${item.minStock} ${item.unit}',
                                      style: TextStyle(
                                        color: item.isOutOfStock
                                            ? AppColors.danger
                                            : AppColors.warning,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: () => showStockTransactionDialog(
                                  context,
                                  preselectedProduct: item,
                                  initialType: TransactionType.stockIn,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                ),
                                icon: const Icon(Icons.add, size: 15),
                                label: const Text(
                                  'Restock',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Distribusi Stok per Kategori',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...byCat.entries.map((entry) {
                    final ratio = totalUnits > 0
                        ? (entry.value / totalUnits).clamp(0.0, 1.0)
                        : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${entry.value} unit',
                                style: const TextStyle(
                                  color: AppColors.primaryRed,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 7,
                              backgroundColor: AppColors.surfaceMuted,
                              color: AppColors.primaryRed,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 17),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            subtitle,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _FilterChipBtn({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? color : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? color : AppColors.borderStrong),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}
