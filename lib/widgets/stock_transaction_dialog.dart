// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/inventory_controller.dart';
import '../models/product_model.dart';
import '../models/stock_transaction_model.dart';
import 'photo_picker_box.dart';

Future<void> showStockTransactionDialog(
  BuildContext context, {
  ProductModel? preselectedProduct,
  TransactionType initialType = TransactionType.stockIn,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _StockTransactionDialog(
      preselectedProduct: preselectedProduct,
      initialType: initialType,
    ),
  );
}

class _StockTransactionDialog extends StatefulWidget {
  final ProductModel? preselectedProduct;
  final TransactionType initialType;

  const _StockTransactionDialog({
    this.preselectedProduct,
    required this.initialType,
  });

  @override
  State<_StockTransactionDialog> createState() =>
      _StockTransactionDialogState();
}

class _StockTransactionDialogState extends State<_StockTransactionDialog> {
  final _formKey = GlobalKey<FormState>();
  final InventoryController _inventoryController =
      Get.find<InventoryController>();

  final _qtyController = TextEditingController(text: '1');
  final _partnerController = TextEditingController();
  final _notesController = TextEditingController();
  final _expiryController = TextEditingController();

  late TransactionType _type;
  String? _selectedProductId;
  String? _photoBase64;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    if (widget.preselectedProduct != null) {
      _selectedProductId = widget.preselectedProduct!.id;
    } else if (_inventoryController.products.isNotEmpty) {
      _selectedProductId = _inventoryController.products.first.id;
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _partnerController.dispose();
    _notesController.dispose();
    _expiryController.dispose();
    super.dispose();
  }

  ProductModel? get _currentProduct {
    if (_selectedProductId == null) return null;
    for (final item in _inventoryController.products) {
      if (item.id == _selectedProductId) return item;
    }
    return null;
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 180)),
      firstDate: now,
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      setState(() => _expiryController.text = '$y-$m-$d');
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final product = _currentProduct;
    if (product == null) return;

    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final result = _inventoryController.recordStockTransaction(
      productId: product.id,
      type: _type,
      quantity: qty,
      partnerOrTarget: _partnerController.text,
      notes: _notesController.text,
      expiryDate:
          _type == TransactionType.stockIn ? _expiryController.text : null,
      photoBase64: _photoBase64,
    );

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(result.message),
        ),
      );
      return;
    }

    Navigator.of(context).pop();

    final updated = result.updatedProduct;
    if (result.triggeredLowStock && updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFD97706),
          duration: const Duration(seconds: 4),
          content: Text(
            '${result.message}\nPERINGATAN STOK MENIPIS: Sisa ${updated.name} tinggal ${updated.stock} ${updated.unit} (Min: ${updated.minStock} ${updated.unit})!',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green.shade700,
          content: Text(result.message),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const cardDark = Color(0xFF111827);
    const inputFill = Color(0xFF1E293B);
    final isStockIn = _type == TransactionType.stockIn;
    final accent =
        isStockIn ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
    final product = _currentProduct;
    final parsedQty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final projectedStock = product == null
        ? 0
        : (isStockIn ? product.stock + parsedQty : product.stock - parsedQty);

    return Dialog(
      backgroundColor: cardDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      isStockIn
                          ? Icons.download_rounded
                          : Icons.upload_rounded,
                      color: accent,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Catat Mutasi Stok Sembako',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _TypeSwitchButton(
                        label: 'Stok Masuk (+)',
                        icon: Icons.add_circle_outline,
                        selected: isStockIn,
                        color: const Color(0xFF10B981),
                        onTap: () => setState(
                          () => _type = TransactionType.stockIn,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TypeSwitchButton(
                        label: 'Stok Keluar (-)',
                        icon: Icons.remove_circle_outline,
                        selected: !isStockIn,
                        color: const Color(0xFFF59E0B),
                        onTap: () => setState(
                          () => _type = TransactionType.stockOut,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                InputDecorator(
                  decoration: _inputDeco(
                    label: 'Pilih Barang Sembako',
                    hint: '',
                    icon: Icons.inventory_2_outlined,
                    fill: inputFill,
                    accent: accent,
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedProductId,
                      isDense: true,
                      isExpanded: true,
                      dropdownColor: inputFill,
                      style: const TextStyle(color: Colors.white, fontSize: 13.5),
                      items: _inventoryController.products
                          .map(
                            (p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                '${p.sku} • ${p.name} (Stok: ${p.stock} ${p.unit})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedProductId = val),
                    ),
                  ),
                ),
                if (product != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: projectedStock < 0
                            ? Colors.redAccent
                            : const Color(0xFF334155),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Stok saat ini: ${product.stock} ${product.unit}',
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          'Stok akhir: $projectedStock ${product.unit}',
                          style: TextStyle(
                            color: projectedStock < 0
                                ? const Color(0xFFF87171)
                                : (projectedStock <= product.minStock
                                    ? const Color(0xFFFBBF24)
                                    : const Color(0xFF34D399)),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _qtyController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDeco(
                    label:
                        'Jumlah (${product?.unit ?? 'Satuan'})',
                    hint: 'Masukkan angka > 0',
                    icon: Icons.production_quantity_limits_rounded,
                    fill: inputFill,
                    accent: accent,
                  ),
                  validator: (v) {
                    final parsed = int.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Jumlah wajib berupa angka lebih dari 0';
                    }
                    if (!isStockIn &&
                        product != null &&
                        parsed > product.stock) {
                      return 'Melebihi sisa stok (${product.stock} ${product.unit})';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _partnerController,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDeco(
                    label: isStockIn
                        ? 'Supplier / Sumber Barang'
                        : 'Tujuan Pengeluaran / Toko',
                    hint: isStockIn
                        ? 'Contoh: Agen Beras Makmur'
                        : 'Contoh: Toko Grosir Pasar Baru',
                    icon: isStockIn
                        ? Icons.local_shipping_outlined
                        : Icons.storefront_outlined,
                    fill: inputFill,
                    accent: accent,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                if (isStockIn) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _expiryController,
                    readOnly: true,
                    onTap: _pickExpiryDate,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDeco(
                      label: 'Tanggal Kedaluwarsa Batch (Opsional)',
                      hint: 'Ketuk untuk pilih tanggal (FEFO)',
                      icon: Icons.event_available_outlined,
                      fill: inputFill,
                      accent: accent,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDeco(
                    label: 'Catatan Tambahan (Opsional)',
                    hint: 'Kondisi kemasan baik / nomor surat jalan',
                    icon: Icons.notes_rounded,
                    fill: inputFill,
                    accent: accent,
                  ),
                ),
                const SizedBox(height: 14),
                PhotoPickerBox(
                  label: isStockIn
                      ? 'Foto Bukti Barang Masuk (Kamera)'
                      : 'Foto Bukti Barang Keluar (Kamera)',
                  initialBase64: _photoBase64,
                  onPhotoChanged: (val) => setState(() => _photoBase64 = val),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF94A3B8),
                          side: const BorderSide(color: Color(0xFF334155)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          isStockIn ? 'Simpan Stok Masuk' : 'Simpan Stok Keluar',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco({
    required String label,
    required String hint,
    required IconData icon,
    required Color fill,
    required Color accent,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
      filled: true,
      fillColor: fill,
      prefixIcon: Icon(icon, color: accent, size: 19),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: accent, width: 1.4),
      ),
    );
  }
}

class _TypeSwitchButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TypeSwitchButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.18)
                : const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : const Color(0xFF334155),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? color : const Color(0xFF94A3B8),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF94A3B8),
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
