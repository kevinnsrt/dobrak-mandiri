import 'package:dobrak_mandiri_app/core/constants/app_constants.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/utils/date_formatter.dart';
import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/data/models/transaction_item.dart';

/// Entitas transaksi lengkap beserta informasi Nota/Faktur PT. Dobrak Mandiri.
class Transaction {
  final int id;
  final String invoiceNumber;
  final DateTime timestamp;
  final String cashierName;
  final String? customerName;
  final List<TransactionItem> items;
  final double grossSubtotal;
  final double totalItemDiscount;
  final DiscountType globalDiscountType;
  final double globalDiscountValue;
  final double globalDiscountAmount;
  final double subtotal;
  final double ppn;
  final double grandTotal;
  final PaymentMethod paymentMethod;
  final String? transferReference;
  final double cashPaid;
  final double change;
  final String status;
  final bool isSynced;

  const Transaction({
    required this.id,
    required this.invoiceNumber,
    required this.timestamp,
    required this.cashierName,
    this.customerName,
    required this.items,
    required this.grossSubtotal,
    this.totalItemDiscount = 0.0,
    this.globalDiscountType = DiscountType.nominal,
    this.globalDiscountValue = 0.0,
    this.globalDiscountAmount = 0.0,
    required this.subtotal,
    required this.ppn,
    required this.grandTotal,
    required this.paymentMethod,
    this.transferReference,
    required this.cashPaid,
    required this.change,
    this.status = 'Lunas',
    this.isSynced = true,
  });

  double get totalDiscount => totalItemDiscount + globalDiscountAmount;

  int get totalItemQuantity =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  bool get isCancelled => status.toLowerCase().contains('batal');

  bool get hasSyntheticSummaryItem =>
      items.length == 1 &&
      items.first.productId == 0 &&
      items.first.sku == '-' &&
      items.first.productName == 'Barang Pesanan';

  Transaction copyWith({
    int? id,
    String? invoiceNumber,
    DateTime? timestamp,
    String? cashierName,
    String? customerName,
    List<TransactionItem>? items,
    double? grossSubtotal,
    double? totalItemDiscount,
    DiscountType? globalDiscountType,
    double? globalDiscountValue,
    double? globalDiscountAmount,
    double? subtotal,
    double? ppn,
    double? grandTotal,
    PaymentMethod? paymentMethod,
    String? transferReference,
    double? cashPaid,
    double? change,
    String? status,
    bool? isSynced,
  }) {
    return Transaction(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      timestamp: timestamp ?? this.timestamp,
      cashierName: cashierName ?? this.cashierName,
      customerName: customerName ?? this.customerName,
      items: items ?? this.items,
      grossSubtotal: grossSubtotal ?? this.grossSubtotal,
      totalItemDiscount: totalItemDiscount ?? this.totalItemDiscount,
      globalDiscountType: globalDiscountType ?? this.globalDiscountType,
      globalDiscountValue: globalDiscountValue ?? this.globalDiscountValue,
      globalDiscountAmount: globalDiscountAmount ?? this.globalDiscountAmount,
      subtotal: subtotal ?? this.subtotal,
      ppn: ppn ?? this.ppn,
      grandTotal: grandTotal ?? this.grandTotal,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      transferReference: transferReference ?? this.transferReference,
      cashPaid: cashPaid ?? this.cashPaid,
      change: change ?? this.change,
      status: status ?? this.status,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    final id = _parseInt(
          json['id_transaksi'] ?? json['id'],
        ) ??
        DateTime.now().millisecondsSinceEpoch;

    final invoiceNumber = json['nomor_struk']?.toString() ??
        json['nomor_faktur']?.toString() ??
        json['invoice']?.toString() ??
        'INV/$id';

    final parsedDate = _parseApiTimestamp(json);

    final pengguna = json['pengguna'] is Map<String, dynamic>
        ? json['pengguna'] as Map<String, dynamic>
        : null;
    final cashierName = pengguna?['nama']?.toString() ??
        pengguna?['name']?.toString() ??
        json['nama_kasir']?.toString() ??
        'Kasir Toko';

    final rawCustomer = json['nama_pelanggan']?.toString() ??
        json['customer_name']?.toString() ??
        json['nama_pembeli']?.toString() ??
        json['pelanggan']?.toString();
    final customerName = (rawCustomer != null &&
            rawCustomer.trim().isNotEmpty &&
            rawCustomer.trim().toLowerCase() != 'null')
        ? rawCustomer.trim()
        : null;

    final List<TransactionItem> parsedItems = [];
    final detailList = json['detail'] ??
        json['items'] ??
        json['details'] ??
        json['detail_transaksi'] ??
        json['transaksi_detail'] ??
        json['rincian'];
    if (detailList is List) {
      for (final raw in detailList) {
        if (raw is Map<String, dynamic>) {
          parsedItems.add(TransactionItem.fromJson(raw));
        }
      }
    }

    final grossFromItems = parsedItems.fold<double>(
      0.0,
      (sum, item) => sum + item.grossTotal,
    );
    final itemDiscountFromItems = parsedItems.fold<double>(
      0.0,
      (sum, item) => sum + item.discountAmount,
    );

    final rawTotal = _parseDouble(
      json['grand_total'] ?? json['total_pembayaran'] ?? json['total'],
    );

    final subtotal = _parseDouble(json['subtotal']) ??
        (grossFromItems > 0
            ? grossFromItems - itemDiscountFromItems
            : (rawTotal ?? 0.0));

    final globalDiscountType =
        DiscountType.fromString(json['jenis_diskon_global']?.toString());
    final globalDiscountValue =
        _parseDouble(json['nilai_diskon_global']) ?? 0.0;
    final globalDiscountAmount =
        _parseDouble(json['diskon_global']) ?? 0.0;

    final totalItemDiscount =
        _parseDouble(json['diskon_item'] ?? json['total_diskon_item']) ??
            itemDiscountFromItems;

    final grossSubtotal = _parseDouble(json['subtotal_kotor']) ??
        (grossFromItems > 0
            ? grossFromItems
            : subtotal + totalItemDiscount + globalDiscountAmount);

    final ppn = _parseDouble(json['ppn'] ?? json['pajak']) ?? 0.0;
    final grandTotal = rawTotal ?? (subtotal + ppn);

    final paymentMethod = PaymentMethod.fromString(
      json['jenis_pembayaran_label']?.toString() ??
          json['jenis_pembayaran']?.toString() ??
          json['metode_pembayaran']?.toString() ??
          json['payment_method']?.toString(),
    );

    final rawTransferRef = json['referensi_transfer']?.toString() ??
        json['catatan_pembayaran']?.toString() ??
        json['no_referensi']?.toString();
    final transferReference = (rawTransferRef != null &&
            rawTransferRef.trim().isNotEmpty &&
            rawTransferRef.trim().toLowerCase() != 'null')
        ? rawTransferRef.trim()
        : null;

    final change = _parseDouble(json['kembalian']) ?? 0.0;
    final cashPaid =
        _parseDouble(json['jumlah_bayar']) ?? (grandTotal + change);

    final status = json['status']?.toString() ?? 'Lunas';
    final isSynced = json['is_synced'] as bool? ?? true;

    return Transaction(
      id: id,
      invoiceNumber: invoiceNumber,
      timestamp: parsedDate,
      cashierName: cashierName,
      customerName: customerName,
      items: parsedItems.isEmpty
          ? [
              TransactionItem(
                productId: 0,
                sku: '-',
                productName: 'Barang Pesanan',
                unitPrice: grandTotal,
                quantity: 1,
              ),
            ]
          : parsedItems,
      grossSubtotal: grossSubtotal,
      totalItemDiscount: totalItemDiscount,
      globalDiscountType: globalDiscountType,
      globalDiscountValue: globalDiscountValue,
      globalDiscountAmount: globalDiscountAmount,
      subtotal: subtotal,
      ppn: ppn,
      grandTotal: grandTotal,
      paymentMethod: paymentMethod,
      transferReference: transferReference,
      cashPaid: cashPaid,
      change: change,
      status: status,
      isSynced: isSynced,
    );
  }

  static int? _parseInt(dynamic val) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val.trim());
    return null;
  }

  static double? _parseDouble(dynamic val) {
    if (val is double) return val;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val.trim());
    return null;
  }

  static DateTime _parseApiTimestamp(Map<String, dynamic> json) {
    final candidates = [
      json['tanggal_transaksi']?.toString(),
      json['created_at']?.toString(),
      json['updated_at']?.toString(),
    ];

    // Prioritaskan string yang membawa informasi zona waktu eksplisit (mis. 'Z' / '+00:00')
    // agar konversi ke zona waktu lokal pengguna (WIB / UTC+7) selalu akurat.
    for (final raw in candidates) {
      if (raw == null || raw.trim().isEmpty) continue;
      final trimmed = raw.trim();
      final hasTz = trimmed.endsWith('Z') ||
          trimmed.endsWith('z') ||
          RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(trimmed);
      if (hasTz) {
        final parsed = DateTime.tryParse(trimmed);
        if (parsed != null) return parsed.toLocal();
      }
    }

    for (final raw in candidates) {
      if (raw == null || raw.trim().isEmpty) continue;
      final parsed = DateTime.tryParse(raw.trim());
      if (parsed != null) return parsed.toLocal();
    }

    return DateTime.now();
  }

  Map<String, dynamic> toJson() {
    return {
      'id_transaksi': id,
      'nomor_struk': invoiceNumber,
      'tanggal_transaksi': timestamp.toIso8601String(),
      'nama_kasir': cashierName,
      if (customerName != null && customerName!.isNotEmpty)
        'nama_pelanggan': customerName,
      'detail': items.map((e) => e.toJson()).toList(),
      'subtotal_kotor': grossSubtotal,
      'diskon_item': totalItemDiscount,
      'jenis_diskon_global': globalDiscountType.name,
      'nilai_diskon_global': globalDiscountValue,
      'diskon_global': globalDiscountAmount,
      'subtotal': subtotal,
      'ppn': ppn,
      'grand_total': grandTotal,
      'total_pembayaran': grandTotal,
      'jenis_pembayaran': paymentMethod.apiValue,
      'jenis_pembayaran_label': paymentMethod.label,
      if (transferReference != null && transferReference!.isNotEmpty)
        'referensi_transfer': transferReference,
      'jumlah_bayar': cashPaid,
      'kembalian': change,
      'status': status,
      'is_synced': isSynced,
    };
  }

  /// Format teks Nota / Faktur resmi untuk disalin atau dibagikan kasir.
  String toReceiptText() {
    final buffer = StringBuffer()
      ..writeln('================================')
      ..writeln(AppConstants.companyName)
      ..writeln(AppConstants.companyTagline)
      ..writeln('--------------------------------')
      ..writeln('No. Faktur : $invoiceNumber')
      ..writeln('Tanggal    : ${DateFormatter.formatDateTime(timestamp)}')
      ..writeln('Kasir      : $cashierName');
    if (customerName != null && customerName!.isNotEmpty) {
      buffer.writeln('Pelanggan  : $customerName');
    }
    buffer.writeln('--------------------------------');

    for (final item in items) {
      buffer.writeln(item.productName);
      buffer.writeln(
        '  ${item.quantity} ${item.unit} x ${CurrencyFormatter.formatRupiah(item.unitPrice)} = ${CurrencyFormatter.formatRupiah(item.grossTotal)}',
      );
      if (item.discountAmount > 0) {
        buffer.writeln(
          '  Diskon item: -${CurrencyFormatter.formatRupiah(item.discountAmount)}',
        );
      }
    }

    buffer
      ..writeln('--------------------------------')
      ..writeln('Subtotal Kotor : ${CurrencyFormatter.formatRupiah(grossSubtotal)}');
    if (totalItemDiscount > 0) {
      buffer.writeln(
        'Diskon Item    : -${CurrencyFormatter.formatRupiah(totalItemDiscount)}',
      );
    }
    if (globalDiscountAmount > 0) {
      buffer.writeln(
        'Diskon Global  : -${CurrencyFormatter.formatRupiah(globalDiscountAmount)}',
      );
    }
    if (ppn > 0) {
      buffer.writeln('PPN (11%)      : ${CurrencyFormatter.formatRupiah(ppn)}');
    }
    buffer
      ..writeln('TOTAL BAYAR    : ${CurrencyFormatter.formatRupiah(grandTotal)}')
      ..writeln('Metode Bayar   : ${paymentMethod.label}');

    if (paymentMethod == PaymentMethod.cash) {
      buffer
        ..writeln('Uang Dibayar   : ${CurrencyFormatter.formatRupiah(cashPaid)}')
        ..writeln('Kembalian      : ${CurrencyFormatter.formatRupiah(change)}');
    } else if (transferReference != null && transferReference!.isNotEmpty) {
      buffer.writeln('Ref. Transfer  : $transferReference');
    }

    buffer
      ..writeln('Status         : $status')
      ..writeln('================================')
      ..writeln('Terima kasih telah berbelanja di')
      ..writeln(AppConstants.companyName);

    return buffer.toString();
  }
}
