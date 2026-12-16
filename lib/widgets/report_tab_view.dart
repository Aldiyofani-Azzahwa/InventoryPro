// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
                  color: const Color(0xFF06B6D4),
                  onTap: () => setState(() => _filterType = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterChipBtn(
                  label: 'Masuk',
                  active: _filterType == 'in',
                  color: const Color(0xFF10B981),
                  onTap: () => setState(() => _filterType = 'in'),
                ),
                const SizedBox(width: 8),
                _FilterChipBtn(
                  label: 'Keluar',
                  active: _filterType == 'out',
                  color: const Color(0xFFF59E0B),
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
                      style: TextStyle(color: Color(0xFF94A3B8)),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final trx = filtered[index];
                      final isIn = trx.type == TransactionType.stockIn;
                      final badgeColor = isIn
                          ? const Color(0xFF10B981)
                          : const Color(0xFFF59E0B);
                      final photoBytes = trx.photoBytes;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF111827),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF1E293B)),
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
                                    color: badgeColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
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
                                    color: Color(0xFF64748B),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${trx.productName} (${trx.productSku})',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${isIn ? 'Supplier' : 'Tujuan'}: ${trx.partnerOrTarget}  •  Stok: ${trx.stockBefore} → ${trx.stockAfter} ${trx.unit}',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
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
                                    color: Color(0xFF38BDF8),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            if (trx.notes.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  'Catatan: ${trx.notes}',
                                  style: const TextStyle(
                                    color: Color(0xFFCBD5E1),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  trx.actorRole == 'admin'
                                      ? Icons.admin_panel_settings_outlined
                                      : Icons.badge_outlined,
                                  size: 14,
                                  color: const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'Oleh: ${trx.actorName} (${trx.actorRole.toUpperCase()})',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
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
                                      foregroundColor: const Color(0xFF22D3EE),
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
              'Laporan Ringkas Gudang Sembako',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Rekapitulasi ketersediaan stok, mutasi keluar-masuk, dan daftar barang wajib restock.',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 640 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.75,
              children: [
                _StatCard(
                  title: 'Jenis Sembako',
                  value: '${controller.totalProductTypes} Item',
                  subtitle: '$photosCount item berfoto',
                  color: const Color(0xFF06B6D4),
                  icon: Icons.inventory_2_outlined,
                ),
                _StatCard(
                  title: 'Total Unit Stok',
                  value: '$totalUnits',
                  subtitle: 'Akumulasi seluruh satuan',
                  color: const Color(0xFF3B82F6),
                  icon: Icons.warehouse_outlined,
                ),
                _StatCard(
                  title: 'Total Stok Masuk',
                  value: '+${controller.totalStockInCount}',
                  subtitle: 'Unit diterima gudang',
                  color: const Color(0xFF10B981),
                  icon: Icons.south_west_rounded,
                ),
                _StatCard(
                  title: 'Total Stok Keluar',
                  value: '-${controller.totalStockOutCount}',
                  subtitle: '${controller.lowStockCount} item menipis',
                  color: const Color(0xFFF59E0B),
                  icon: Icons.north_east_rounded,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: lowItems.isEmpty
                      ? const Color(0xFF10B981).withValues(alpha: 0.35)
                      : const Color(0xFFF59E0B).withValues(alpha: 0.5),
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
                            ? const Color(0xFF10B981)
                            : const Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lowItems.isEmpty
                              ? 'Semua Stok Sembako Aman'
                              : 'Prioritas Restock (${lowItems.length} Barang Menipis)',
                          style: const TextStyle(
                            color: Colors.white,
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
                      'Tidak ada barang sembako yang berada di bawah batas minimum.',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                    )
                  else
                    ...lowItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(10),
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
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      'Sisa: ${item.stock} ${item.unit} • Minimum: ${item.minStock} ${item.unit}',
                                      style: TextStyle(
                                        color: item.isOutOfStock
                                            ? const Color(0xFFF87171)
                                            : const Color(0xFFFBBF24),
                                        fontSize: 12,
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
                                  backgroundColor: const Color(0xFF10B981),
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                ),
                                icon: const Icon(Icons.add, size: 15),
                                label: const Text(
                                  'Restock',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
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
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1E293B)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Distribusi Stok per Kategori Sembako',
                    style: TextStyle(
                      color: Colors.white,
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
                                  color: Color(0xFFCBD5E1),
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${entry.value} unit',
                                style: const TextStyle(
                                  color: Color(0xFF22D3EE),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 7,
                              backgroundColor: const Color(0xFF1E293B),
                              color: const Color(0xFF06B6D4),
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
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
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
                    color: Color(0xFF94A3B8),
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            subtitle,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 11),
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
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.2)
              : const Color(0xFF111827),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? color : const Color(0xFF334155),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF94A3B8),
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}
