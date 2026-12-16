// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/inventory_controller.dart';
import '../models/product_model.dart';
import 'photo_picker_box.dart';

Future<void> showProductFormDialog(
  BuildContext context, {
  ProductModel? existingProduct,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ProductFormDialog(existingProduct: existingProduct),
  );
}

class _ProductFormDialog extends StatefulWidget {
  final ProductModel? existingProduct;

  const _ProductFormDialog({this.existingProduct});

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final InventoryController _inventoryController =
      Get.find<InventoryController>();

  late final TextEditingController _skuController;
  late final TextEditingController _nameController;
  late final TextEditingController _initialStockController;
  late final TextEditingController _minStockController;

  late String _selectedCategory;
  late String _selectedUnit;
  String? _photoBase64;
  bool _photoCleared = false;

  bool get _isEdit => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existingProduct;
    _skuController = TextEditingController(text: item?.sku ?? '');
    _nameController = TextEditingController(text: item?.name ?? '');
    _initialStockController = TextEditingController(
      text: item != null ? item.stock.toString() : '0',
    );
    _minStockController = TextEditingController(
      text: item != null ? item.minStock.toString() : '10',
    );
    _selectedCategory = item != null &&
            ProductModel.categories.contains(item.category)
        ? item.category
        : ProductModel.categories.first;
    _selectedUnit = item != null && ProductModel.units.contains(item.unit)
        ? item.unit
        : ProductModel.units.first;
    _photoBase64 = item?.photoBase64;
  }

  @override
  void dispose() {
    _skuController.dispose();
    _nameController.dispose();
    _initialStockController.dispose();
    _minStockController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final minStock = int.tryParse(_minStockController.text.trim()) ?? 0;
    String? error;

    if (_isEdit) {
      error = _inventoryController.updateProduct(
        productId: widget.existingProduct!.id,
        sku: _skuController.text,
        name: _nameController.text,
        category: _selectedCategory,
        unit: _selectedUnit,
        minStock: minStock,
        photoBase64: _photoBase64,
        clearPhoto: _photoCleared && _photoBase64 == null,
      );
    } else {
      final initialStock =
          int.tryParse(_initialStockController.text.trim()) ?? 0;
      error = _inventoryController.addProduct(
        sku: _skuController.text,
        name: _nameController.text,
        category: _selectedCategory,
        unit: _selectedUnit,
        initialStock: initialStock,
        minStock: minStock,
        photoBase64: _photoBase64,
      );
    }

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(error),
        ),
      );
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.green.shade700,
        content: Text(
          _isEdit
              ? 'Data barang sembako berhasil diperbarui.'
              : 'Barang sembako baru berhasil ditambahkan.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const cardDark = Color(0xFF111827);
    const inputFill = Color(0xFF1E293B);
    const accentCyan = Color(0xFF06B6D4);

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
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accentCyan.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _isEdit ? Icons.edit_note_rounded : Icons.add_box_outlined,
                        color: accentCyan,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEdit
                            ? 'Edit Barang Sembako'
                            : 'Tambah Barang Sembako',
                        style: const TextStyle(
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
                const SizedBox(height: 14),
                PhotoPickerBox(
                  label: 'Foto Kemasan / Barang Sembako (Kamera)',
                  initialBase64: _photoBase64,
                  onPhotoChanged: (base64) {
                    setState(() {
                      _photoBase64 = base64;
                      _photoCleared = base64 == null;
                    });
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _skuController,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(color: Colors.white),
                  decoration: _fieldDecoration(
                    label: 'Kode SKU',
                    hint: 'Contoh: SMB-007',
                    icon: Icons.qr_code_2_rounded,
                    fill: inputFill,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: _fieldDecoration(
                    label: 'Nama Barang Sembako',
                    hint: 'Contoh: Kopi Bubuk Sachet (Isi 120)',
                    icon: Icons.inventory_2_outlined,
                    fill: inputFill,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: InputDecorator(
                        decoration: _fieldDecoration(
                          label: 'Kategori',
                          hint: '',
                          icon: Icons.category_outlined,
                          fill: inputFill,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategory,
                            isDense: true,
                            isExpanded: true,
                            dropdownColor: const Color(0xFF1E293B),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                            ),
                            items: ProductModel.categories
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(
                                      c,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedCategory = val);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: InputDecorator(
                        decoration: _fieldDecoration(
                          label: 'Satuan',
                          hint: '',
                          icon: Icons.straighten_outlined,
                          fill: inputFill,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedUnit,
                            isDense: true,
                            isExpanded: true,
                            dropdownColor: const Color(0xFF1E293B),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                            ),
                            items: ProductModel.units
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedUnit = val);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (!_isEdit) ...[
                      Expanded(
                        child: TextFormField(
                          controller: _initialStockController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: _fieldDecoration(
                            label: 'Stok Awal',
                            hint: '0',
                            icon: Icons.numbers_rounded,
                            fill: inputFill,
                          ),
                          validator: (v) {
                            final parsed = int.tryParse(v?.trim() ?? '');
                            if (parsed == null || parsed < 0) {
                              return 'Angka >= 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: TextFormField(
                        controller: _minStockController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white),
                        decoration: _fieldDecoration(
                          label: 'Batas Stok Minimum',
                          hint: '10',
                          icon: Icons.warning_amber_rounded,
                          fill: inputFill,
                        ),
                        validator: (v) {
                          final parsed = int.tryParse(v?.trim() ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'Angka >= 0';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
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
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          _isEdit ? 'Simpan Perubahan' : 'Simpan Barang',
                          style: const TextStyle(fontWeight: FontWeight.w700),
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

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    required IconData icon,
    required Color fill,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
      filled: true,
      fillColor: fill,
      prefixIcon: Icon(icon, color: const Color(0xFF06B6D4), size: 19),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF06B6D4), width: 1.4),
      ),
    );
  }
}
