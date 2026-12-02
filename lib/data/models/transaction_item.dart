import 'package:dobrak_mandiri_app/data/models/cart_item.dart';

/// Detail item transaksi pada Nota/Faktur dan Riwayat Transaksi.
class TransactionItem {
  final int productId;
  final String sku;
  final String productName;
  final String unit;
  final double unitPrice;
  final int quantity;
  final DiscountType discountType;
  final double discountValue;
  final double discountAmount;

  const TransactionItem({
    required this.productId,
    required this.sku,
    required this.productName,
    this.unit = 'Unit',
    required this.unitPrice,
    required this.quantity,
    this.discountType = DiscountType.nominal,
    this.discountValue = 0.0,
    this.discountAmount = 0.0,
  });

  double get grossTotal => unitPrice * quantity;
  double get totalPrice => (grossTotal - discountAmount).clamp(0.0, double.infinity);

  factory TransactionItem.fromCartItem(CartItem cartItem) {
    return TransactionItem(
      productId: cartItem.product.id,
      sku: cartItem.product.sku,
      productName: cartItem.product.name,
      unit: cartItem.product.unit,
      unitPrice: cartItem.product.price,
      quantity: cartItem.quantity,
      discountType: cartItem.discountType,
      discountValue: cartItem.discountValue,
      discountAmount: cartItem.discountAmount,
    );
  }

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    final prod = json['produk'] is Map<String, dynamic>
        ? json['produk'] as Map<String, dynamic>
        : (json['barang'] is Map<String, dynamic>
            ? json['barang'] as Map<String, dynamic>
            : (json['product'] is Map<String, dynamic>
                ? json['product'] as Map<String, dynamic>
                : null));

    final productId = _parseInt(
      json['id_produk'] ?? prod?['id_produk'] ?? prod?['id'],
      fallback: 0,
    );

    final sku = json['kode_sku']?.toString() ??
        prod?['kode_sku']?.toString() ??
        prod?['sku']?.toString() ??
        '';

    final productName = prod?['nama_produk']?.toString() ??
        prod?['nama']?.toString() ??
        prod?['name']?.toString() ??
        json['nama_produk']?.toString() ??
        json['nama']?.toString() ??
        json['name']?.toString() ??
        'Produk Barang';

    final unit = json['satuan']?.toString() ??
        prod?['satuan']?.toString() ??
        'Unit';

    final qty = _parseInt(
      json['jumlah'] ?? json['kuantitas'] ?? json['qty'],
      fallback: 1,
    );

    final safeQty = qty <= 0 ? 1 : qty;

    final rawSubtotal = _parseDouble(json['subtotal']);
    final unitPrice = _parseDouble(
          json['harga'] ??
              json['harga_satuan'] ??
              json['harga_jual'] ??
              prod?['harga'] ??
              prod?['harga_jual'],
        ) ??
        (rawSubtotal != null ? rawSubtotal / safeQty : 0.0);

    final discountType = DiscountType.fromString(
      json['jenis_diskon']?.toString() ?? json['discount_type']?.toString(),
    );
    final discountValue =
        _parseDouble(json['nilai_diskon'] ?? json['discount_value']) ?? 0.0;
    final discountAmount = _parseDouble(
          json['diskon'] ??
              json['diskon_item'] ??
              json['potongan'] ??
              json['discount'],
        ) ??
        0.0;

    return TransactionItem(
      productId: productId,
      sku: sku,
      productName: productName,
      unit: unit,
      unitPrice: unitPrice,
      quantity: safeQty,
      discountType: discountType,
      discountValue: discountValue,
      discountAmount: discountAmount,
    );
  }

  static int _parseInt(dynamic val, {int fallback = 0}) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val.trim()) ?? fallback;
    return fallback;
  }

  static double? _parseDouble(dynamic val) {
    if (val is double) return val;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val.trim());
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id_produk': productId,
      'kode_sku': sku,
      'nama_produk': productName,
      'satuan': unit,
      'harga': unitPrice,
      'jumlah': quantity,
      'jenis_diskon': discountType.name,
      'nilai_diskon': discountValue,
      'diskon': discountAmount,
      'subtotal': totalPrice,
    };
  }

  Map<String, dynamic> toApiPayload() {
    return {
      'id_produk': productId,
      'jumlah': quantity,
      if (discountAmount > 0) 'diskon': discountAmount,
    };
  }
}
