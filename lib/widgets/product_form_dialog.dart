import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/themes/app_theme.dart';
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
    _selectedCategory =
        item != null && ProductModel.categories.contains(item.category)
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
        SnackBar(backgroundColor: AppColors.danger, content: Text(error)),
      );
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.success,
        content: Text(
          _isEdit
              ? 'Data barang berhasil diperbarui.'
              : 'Barang baru berhasil ditambahkan.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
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
                        color: AppColors.primaryRedSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _isEdit
                            ? Icons.edit_note_rounded
                            : Icons.add_box_outlined,
                        color: AppColors.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEdit ? 'Edit Data Barang' : 'Tambah Barang Baru',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                PhotoPickerBox(
                  label: 'Foto Kemasan / Barang (Kamera)',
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
                  decoration: const InputDecoration(
                    labelText: 'Kode Barang / SKU',
                    hintText: 'Contoh: BRS001',
                    prefixIcon: Icon(Icons.qr_code_2_rounded, size: 19),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Barang',
                    hintText: 'Contoh: Beras Premium 25kg',
                    prefixIcon: Icon(Icons.inventory_2_outlined, size: 19),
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
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          prefixIcon: Icon(Icons.category_outlined, size: 19),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategory,
                            isDense: true,
                            isExpanded: true,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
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
                        decoration: const InputDecoration(
                          labelText: 'Satuan',
                          prefixIcon: Icon(Icons.straighten_outlined, size: 19),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedUnit,
                            isDense: true,
                            isExpanded: true,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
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
                          decoration: const InputDecoration(
                            labelText: 'Stok Awal',
                            hintText: '0',
                            prefixIcon: Icon(Icons.numbers_rounded, size: 19),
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
                        decoration: const InputDecoration(
                          labelText: 'Batas Stok Minimum',
                          hintText: '10',
                          prefixIcon: Icon(
                            Icons.warning_amber_rounded,
                            size: 19,
                          ),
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
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: Text(
                          _isEdit ? 'Simpan Perubahan' : 'Simpan Barang',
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
}
