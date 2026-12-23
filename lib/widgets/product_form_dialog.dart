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
  late bool _autoGenerateSku;
  int _skuHighlightTick = 0;

  bool get _isEdit => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existingProduct;
    _selectedCategory =
        item != null && ProductModel.categories.contains(item.category)
        ? item.category
        : ProductModel.categories.first;
    _selectedUnit = item != null && ProductModel.units.contains(item.unit)
        ? item.unit
        : ProductModel.units.first;

    _autoGenerateSku = !_isEdit;
    final initialSku = _isEdit
        ? item!.sku
        : _inventoryController.generateNextSku(_selectedCategory);

    _skuController = TextEditingController(text: initialSku);
    _nameController = TextEditingController(text: item?.name ?? '');
    _initialStockController = TextEditingController(
      text: item != null ? item.stock.toString() : '0',
    );
    _minStockController = TextEditingController(
      text: item != null ? item.minStock.toString() : '10',
    );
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

  void _applyAutoSkuForCategory(String category) {
    final generated = _inventoryController.generateNextSku(
      category,
      excludeProductId: widget.existingProduct?.id,
    );
    _skuController.text = generated;
    _skuHighlightTick++;
  }

  void _onCategoryChanged(String? val) {
    if (val == null || val == _selectedCategory) return;
    setState(() {
      _selectedCategory = val;
      if (_autoGenerateSku) {
        _applyAutoSkuForCategory(val);
      }
    });
  }

  void _toggleAutoSku() {
    setState(() {
      _autoGenerateSku = !_autoGenerateSku;
      if (_autoGenerateSku) {
        _applyAutoSkuForCategory(_selectedCategory);
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final minStock = int.tryParse(_minStockController.text.trim()) ?? 0;
    final skuToSave = _autoGenerateSku
        ? _inventoryController.generateNextSku(
            _selectedCategory,
            excludeProductId: widget.existingProduct?.id,
          )
        : _skuController.text;
    String? error;

    if (_isEdit) {
      error = _inventoryController.updateProduct(
        productId: widget.existingProduct!.id,
        sku: skuToSave,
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
        sku: skuToSave,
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
              ? 'Data barang ($skuToSave) berhasil diperbarui.'
              : 'Barang baru ($skuToSave) berhasil ditambahkan.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catStyle = CategoryVisualStyle.of(_selectedCategory);
    final prefix = ProductModel.skuPrefixForCategory(_selectedCategory);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Gradien Merah Putih
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              decoration: const BoxDecoration(
                gradient: AppColors.softHeaderGradient,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _isEdit
                          ? Icons.edit_note_rounded
                          : Icons.add_box_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEdit ? 'Edit Data Barang' : 'Tambah Barang Baru',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isEdit
                              ? 'Perbarui detail master sembako Kopdes'
                              : 'Pilih kategori — kode barang terbuat otomatis',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                      const SizedBox(height: 16),
                      // Pilih Kategori & Satuan dulu agar Kode Barang langsung ter-generate
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Kategori Barang',
                                prefixIcon: Icon(
                                  catStyle.icon,
                                  size: 19,
                                  color: catStyle.color,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedCategory,
                                  isDense: true,
                                  isExpanded: true,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  items: ProductModel.categories.map((c) {
                                    final st = CategoryVisualStyle.of(c);
                                    final pfx =
                                        ProductModel.skuPrefixForCategory(c);
                                    return DropdownMenuItem(
                                      value: c,
                                      child: Row(
                                        children: [
                                          Icon(
                                            st.icon,
                                            size: 16,
                                            color: st.color,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              c,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: st.softBg,
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                            child: Text(
                                              pfx,
                                              style: TextStyle(
                                                color: st.color,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: _onCategoryChanged,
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
                                prefixIcon: Icon(
                                  Icons.straighten_outlined,
                                  size: 19,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedUnit,
                                  isDense: true,
                                  isExpanded: true,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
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
                      // Kartu Kode Barang Otomatis berdasarkan Kategori
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _autoGenerateSku
                              ? catStyle.softBg.withValues(alpha: 0.55)
                              : AppColors.surfaceMuted.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _autoGenerateSku
                                ? catStyle.color.withValues(alpha: 0.35)
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 15,
                                  color: _autoGenerateSku
                                      ? catStyle.color
                                      : AppColors.textMuted,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _autoGenerateSku
                                        ? 'Kode Barang Otomatis (Prefix $prefix)'
                                        : 'Mode Kode Manual',
                                    style: TextStyle(
                                      color: _autoGenerateSku
                                          ? catStyle.color
                                          : AppColors.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: _toggleAutoSku,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _autoGenerateSku
                                              ? Icons.edit_outlined
                                              : Icons.autorenew_rounded,
                                          size: 13,
                                          color: AppColors.primaryRed,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _autoGenerateSku
                                              ? 'Ubah Manual'
                                              : 'Pakai Otomatis',
                                          style: const TextStyle(
                                            color: AppColors.primaryRed,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: TextFormField(
                                key: ValueKey(
                                  'sku_${_autoGenerateSku}_$_skuHighlightTick',
                                ),
                                controller: _skuController,
                                readOnly: _autoGenerateSku,
                                textCapitalization:
                                    TextCapitalization.characters,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: _autoGenerateSku
                                      ? AppColors.textPrimary
                                      : AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Kode Barang / SKU',
                                  hintText: 'Contoh: $prefix-001',
                                  fillColor: _autoGenerateSku
                                      ? Colors.white
                                      : AppColors.surface,
                                  prefixIcon: Icon(
                                    Icons.qr_code_2_rounded,
                                    size: 20,
                                    color: _autoGenerateSku
                                        ? catStyle.color
                                        : AppColors.textSecondary,
                                  ),
                                  suffixIcon: _autoGenerateSku
                                      ? Padding(
                                          padding: const EdgeInsets.only(
                                            right: 10,
                                          ),
                                          child: Chip(
                                            label: const Text(
                                              'OTOMATIS',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                            backgroundColor: catStyle.color,
                                            side: BorderSide.none,
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                          ),
                                        )
                                      : null,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Wajib diisi'
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Barang',
                          hintText: 'Contoh: Beras Premium 25kg',
                          prefixIcon: Icon(
                            Icons.inventory_2_outlined,
                            size: 19,
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Wajib diisi'
                            : null,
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
                                  prefixIcon: Icon(
                                    Icons.numbers_rounded,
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
                            child: ElevatedButton.icon(
                              onPressed: _submit,
                              icon: Icon(
                                _isEdit
                                    ? Icons.save_outlined
                                    : Icons.check_circle_outline_rounded,
                                size: 18,
                              ),
                              label: Text(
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
          ],
        ),
      ),
    );
  }
}
