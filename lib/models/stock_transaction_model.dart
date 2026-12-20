import 'dart:convert';
import 'dart:typed_data';

enum TransactionType {
  stockIn,
  stockOut;

  String get key => this == TransactionType.stockIn ? 'in' : 'out';

  String get label =>
      this == TransactionType.stockIn ? 'Stok Masuk' : 'Stok Keluar';

  static TransactionType fromKey(String? raw) {
    if (raw?.trim().toLowerCase() == 'out') {
      return TransactionType.stockOut;
    }
    return TransactionType.stockIn;
  }
}

class StockTransactionModel {
  final String id;
  final String productId;
  final String productSku;
  final String productName;
  final String unit;
  final TransactionType type;
  final int quantity;
  final int stockBefore;
  final int stockAfter;
  final String partnerOrTarget;
  final String notes;
  final String? expiryDate;
  final String? photoBase64;
  final String actorName;
  final String actorRole;
  final DateTime createdAt;

  const StockTransactionModel({
    required this.id,
    required this.productId,
    required this.productSku,
    required this.productName,
    required this.unit,
    required this.type,
    required this.quantity,
    required this.stockBefore,
    required this.stockAfter,
    required this.partnerOrTarget,
    required this.notes,
    this.expiryDate,
    this.photoBase64,
    required this.actorName,
    required this.actorRole,
    required this.createdAt,
  });

  bool get hasPhoto => photoBase64 != null && photoBase64!.trim().isNotEmpty;

  Uint8List? get photoBytes {
    if (!hasPhoto) return null;
    try {
      return base64Decode(photoBase64!);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'productSku': productSku,
      'productName': productName,
      'unit': unit,
      'type': type.key,
      'quantity': quantity,
      'stockBefore': stockBefore,
      'stockAfter': stockAfter,
      'partnerOrTarget': partnerOrTarget,
      'notes': notes,
      'expiryDate': expiryDate,
      'photoBase64': photoBase64,
      'actorName': actorName,
      'actorRole': actorRole,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory StockTransactionModel.fromMap(Map<String, dynamic> map) {
    return StockTransactionModel(
      id: map['id']?.toString() ?? '',
      productId: map['productId']?.toString() ?? '',
      productSku: map['productSku']?.toString() ?? '',
      productName: map['productName']?.toString() ?? '',
      unit: map['unit']?.toString() ?? 'Unit',
      type: TransactionType.fromKey(map['type']?.toString()),
      quantity: int.tryParse(map['quantity']?.toString() ?? '0') ?? 0,
      stockBefore: int.tryParse(map['stockBefore']?.toString() ?? '0') ?? 0,
      stockAfter: int.tryParse(map['stockAfter']?.toString() ?? '0') ?? 0,
      partnerOrTarget: map['partnerOrTarget']?.toString() ?? '-',
      notes: map['notes']?.toString() ?? '',
      expiryDate: map['expiryDate']?.toString(),
      photoBase64: map['photoBase64']?.toString(),
      actorName: map['actorName']?.toString() ?? 'Petugas Gudang',
      actorRole: map['actorRole']?.toString() ?? 'petugas',
      createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
