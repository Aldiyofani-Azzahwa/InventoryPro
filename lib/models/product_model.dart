import 'dart:convert';
import 'dart:typed_data';

class ProductModel {
  static const List<String> categories = [
    'Beras',
    'Minyak Goreng',
    'Gula',
    'Tepung',
    'Telur',
    'Mie & Instan',
    'Bumbu & Lainnya',
  ];

  static const Map<String, String> categorySkuPrefixes = {
    'Beras': 'BRS',
    'Minyak Goreng': 'MYK',
    'Gula': 'GLA',
    'Tepung': 'TPG',
    'Telur': 'TLR',
    'Mie & Instan': 'MIE',
    'Bumbu & Lainnya': 'BMB',
  };

  static String skuPrefixForCategory(String category) {
    final mapped = categorySkuPrefixes[category];
    if (mapped != null) return mapped;
    final clean = category.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (clean.length >= 3) return clean.substring(0, 3);
    if (clean.isNotEmpty) return clean.padRight(3, 'X');
    return 'SMB';
  }

  static const List<String> units = [
    'Karung',
    'Dus',
    'Kg',
    'Liter',
    'Peti',
    'Pak',
    'Pcs',
  ];

  final String id;
  final String sku;
  final String name;
  final String category;
  final String unit;
  final int stock;
  final int minStock;
  final String? photoBase64;
  final DateTime updatedAt;

  const ProductModel({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.unit,
    required this.stock,
    required this.minStock,
    this.photoBase64,
    required this.updatedAt,
  });

  bool get isOutOfStock => stock <= 0;
  bool get isLowStock => stock <= minStock;
  int get restockNeeded => stock < minStock ? (minStock - stock) : 0;
  bool get hasPhoto => photoBase64 != null && photoBase64!.trim().isNotEmpty;

  Uint8List? get photoBytes {
    if (!hasPhoto) return null;
    try {
      return base64Decode(photoBase64!);
    } catch (_) {
      return null;
    }
  }

  ProductModel copyWith({
    String? id,
    String? sku,
    String? name,
    String? category,
    String? unit,
    int? stock,
    int? minStock,
    String? photoBase64,
    bool clearPhoto = false,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sku': sku,
      'name': name,
      'category': category,
      'unit': unit,
      'stock': stock,
      'minStock': minStock,
      'photoBase64': photoBase64,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id']?.toString() ?? '',
      sku: map['sku']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      category: map['category']?.toString() ?? categories.first,
      unit: map['unit']?.toString() ?? units.first,
      stock: int.tryParse(map['stock']?.toString() ?? '0') ?? 0,
      minStock: int.tryParse(map['minStock']?.toString() ?? '5') ?? 5,
      photoBase64: map['photoBase64']?.toString(),
      updatedAt: DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
