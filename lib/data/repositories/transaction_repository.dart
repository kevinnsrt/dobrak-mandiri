import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/data/models/transaction.dart';
import 'package:dobrak_mandiri_app/data/models/transaction_item.dart';
import 'package:dobrak_mandiri_app/data/repositories/inventory_repository.dart';
import 'package:dobrak_mandiri_app/data/services/api_client.dart';
import 'package:dobrak_mandiri_app/data/services/local_storage_service.dart';
import 'package:dobrak_mandiri_app/data/services/transaction_service.dart';
import 'package:flutter/foundation.dart';

class CheckoutResult {
  final bool isSuccess;
  final String message;
  final Transaction? transaction;
  final bool isOfflineSaved;

  const CheckoutResult({
    required this.isSuccess,
    required this.message,
    this.transaction,
    this.isOfflineSaved = false,
  });
}

/// Single Source of Truth untuk riwayat transaksi & pemrosesan checkout POS.
class TransactionRepository {
  TransactionRepository({
    required TransactionService transactionService,
    required LocalStorageService localStorage,
    required InventoryRepository inventoryRepository,
  })  : _transactionService = transactionService,
        _localStorage = localStorage,
        _inventoryRepository = inventoryRepository;

  final TransactionService _transactionService;
  final LocalStorageService _localStorage;
  final InventoryRepository _inventoryRepository;

  List<Transaction> _transactions = [];
  bool _isOfflineFallback = false;
  String? _lastSyncMessage;

  List<Transaction> get transactions => List.unmodifiable(_transactions);
  bool get isOfflineFallback => _isOfflineFallback;
  String? get lastSyncMessage => _lastSyncMessage;

  Future<RepositoryActionResult<List<Transaction>>> loadTransactions() async {
    final localCached = await _localStorage.loadTransactions();
    final session = await _localStorage.loadSession();
    final isDemoSession = session?.isLocalDemo ?? false;

    if (isDemoSession) {
      _transactions = _sortByNewest(localCached);
      _isOfflineFallback = true;
      _lastSyncMessage =
          'Mode Lokal/Offline aktif. Riwayat transaksi dimuat dari perangkat.';
      return RepositoryActionResult(
        isSuccess: true,
        message: _lastSyncMessage!,
        data: transactions,
        isOfflineMode: true,
      );
    }

    try {
      // Sinkronkan transaksi offline yang belum terkirim ke server (jika ada).
      final unsyncedLocal = localCached.where((t) => !t.isSynced).toList();
      final stillUnsynced = <Transaction>[];
      for (final offlineTrx in unsyncedLocal) {
        try {
          final res = await _transactionService.createTransaction(
            transaction: offlineTrx,
          );
          final serverId = (res['id_transaksi'] as num?)?.toInt() ??
              (res['id'] as num?)?.toInt() ??
              offlineTrx.id;
          final serverInvoice = res['nomor_struk']?.toString() ??
              res['nomor_faktur']?.toString() ??
              res['invoice']?.toString() ??
              offlineTrx.invoiceNumber;
          final syncedTrx = offlineTrx.copyWith(
            id: serverId,
            invoiceNumber: serverInvoice,
            isSynced: true,
          );
          await _localStorage.saveTransactionMetadata(syncedTrx);
        } on ApiNetworkException {
          stillUnsynced.add(offlineTrx);
        } catch (e) {
          debugPrint('Gagal sinkron transaksi offline ${offlineTrx.invoiceNumber}: $e');
          stillUnsynced.add(offlineTrx);
        }
      }

      final remoteList = await _transactionService.fetchTransactions();
      final metadataMap = await _localStorage.loadTransactionMetadataMap();
      final cachedById = {for (final t in localCached) if (t.id > 0) t.id: t};
      final cachedByInv = {
        for (final t in localCached)
          if (t.invoiceNumber.isNotEmpty) t.invoiceNumber: t,
      };

      // Hydrate detail produk aktual jika endpoint daftar /transaksi tidak menyertakan array detail.
      final hydratedRemote = await _hydrateMissingDetails(
        remoteList: remoteList,
        metadataMap: metadataMap,
        cachedById: cachedById,
        cachedByInv: cachedByInv,
      );

      final mergedRemote = hydratedRemote.map((trx) {
        final savedMeta = _lookupSavedTransaction(
          trx,
          metadataMap: metadataMap,
          cachedById: cachedById,
          cachedByInv: cachedByInv,
        );
        return _mergeWithSavedMetadata(trx, savedMeta);
      }).toList();

      final merged = <Transaction>[
        ...stillUnsynced,
        ...mergedRemote,
      ];
      _transactions = _sortByNewest(merged);
      await _localStorage.saveTransactions(_transactions);

      _isOfflineFallback = false;
      _lastSyncMessage = null;

      return RepositoryActionResult(
        isSuccess: true,
        message: 'Riwayat transaksi berhasil dimuat.',
        data: transactions,
      );
    } on ApiNetworkException catch (e) {
      _transactions = _sortByNewest(localCached);
      _isOfflineFallback = true;
      _lastSyncMessage = e.message;

      return RepositoryActionResult(
        isSuccess: true,
        message: e.message,
        data: transactions,
        isOfflineMode: true,
      );
    } on ApiHttpException catch (e) {
      _transactions = _sortByNewest(localCached);
      _isOfflineFallback = true;
      _lastSyncMessage = e.message;

      return RepositoryActionResult(
        isSuccess: false,
        message: e.message,
        data: transactions,
        isOfflineMode: true,
      );
    } catch (e) {
      debugPrint('Unexpected error loading transactions: $e');
      _transactions = _sortByNewest(localCached);
      _isOfflineFallback = true;
      _lastSyncMessage = 'Gagal memuat riwayat transaksi dari server.';

      return RepositoryActionResult(
        isSuccess: false,
        message: _lastSyncMessage!,
        data: transactions,
        isOfflineMode: true,
      );
    }
  }

  Future<List<Transaction>> _hydrateMissingDetails({
    required List<Transaction> remoteList,
    required Map<String, Map<String, dynamic>> metadataMap,
    required Map<int, Transaction> cachedById,
    required Map<String, Transaction> cachedByInv,
  }) async {
    final result = List<Transaction>.from(remoteList);
    final indicesToFetch = <int>[];

    for (var i = 0; i < result.length; i++) {
      final trx = result[i];
      if (!trx.hasSyntheticSummaryItem || trx.id <= 0) continue;
      final saved = _lookupSavedTransaction(
        trx,
        metadataMap: metadataMap,
        cachedById: cachedById,
        cachedByInv: cachedByInv,
      );
      if (saved != null && !saved.hasSyntheticSummaryItem) continue;
      indicesToFetch.add(i);
    }

    const batchSize = 6;
    for (var start = 0; start < indicesToFetch.length; start += batchSize) {
      final end = (start + batchSize).clamp(0, indicesToFetch.length);
      final chunk = indicesToFetch.sublist(start, end);
      await Future.wait(
        chunk.map((idx) async {
          final target = result[idx];
          try {
            final detail = await _transactionService.fetchTransactionDetail(target.id);
            if (detail != null && !detail.hasSyntheticSummaryItem) {
              result[idx] = _mergeWithSavedMetadata(detail, target);
              await _localStorage.saveTransactionMetadata(result[idx]);
            }
          } catch (_) {
            // Abaikan error per-item agar daftar transaksi tetap tampil.
          }
        }),
      );
    }

    return result;
  }

  Transaction? _lookupSavedTransaction(
    Transaction target, {
    required Map<String, Map<String, dynamic>> metadataMap,
    required Map<int, Transaction> cachedById,
    required Map<String, Transaction> cachedByInv,
  }) {
    final metaJson = metadataMap['id:${target.id}'] ??
        metadataMap['inv:${target.invoiceNumber}'];
    if (metaJson != null) {
      try {
        return Transaction.fromJson(metaJson);
      } catch (_) {}
    }
    return cachedById[target.id] ?? cachedByInv[target.invoiceNumber];
  }

  Transaction _mergeWithSavedMetadata(
    Transaction primary,
    Transaction? fallback,
  ) {
    if (fallback == null) return primary;

    final resolvedItems =
        primary.hasSyntheticSummaryItem && !fallback.hasSyntheticSummaryItem
            ? fallback.items
            : primary.items;

    final primaryHasDiscounts =
        primary.totalItemDiscount > 0 || primary.globalDiscountAmount > 0;
    final fallbackHasDiscounts =
        fallback.totalItemDiscount > 0 || fallback.globalDiscountAmount > 0;
    final shouldRestoreFinancials = !primaryHasDiscounts &&
        (fallbackHasDiscounts ||
            (primary.ppn == 0 && fallback.ppn > 0) ||
            (primary.grandTotal != fallback.grandTotal &&
                fallback.grandTotal > 0));

    return primary.copyWith(
      items: resolvedItems,
      customerName: (primary.customerName != null &&
              primary.customerName!.isNotEmpty)
          ? primary.customerName
          : fallback.customerName,
      transferReference: (primary.transferReference != null &&
              primary.transferReference!.isNotEmpty)
          ? primary.transferReference
          : fallback.transferReference,
      grossSubtotal: shouldRestoreFinancials
          ? fallback.grossSubtotal
          : primary.grossSubtotal,
      totalItemDiscount: primary.totalItemDiscount > 0
          ? primary.totalItemDiscount
          : fallback.totalItemDiscount,
      globalDiscountType: shouldRestoreFinancials
          ? fallback.globalDiscountType
          : primary.globalDiscountType,
      globalDiscountValue: shouldRestoreFinancials
          ? fallback.globalDiscountValue
          : primary.globalDiscountValue,
      globalDiscountAmount: primary.globalDiscountAmount > 0
          ? primary.globalDiscountAmount
          : fallback.globalDiscountAmount,
      subtotal: shouldRestoreFinancials ? fallback.subtotal : primary.subtotal,
      ppn: primary.ppn > 0 ? primary.ppn : fallback.ppn,
      grandTotal:
          shouldRestoreFinancials ? fallback.grandTotal : primary.grandTotal,
      cashPaid: shouldRestoreFinancials ? fallback.cashPaid : primary.cashPaid,
      change: shouldRestoreFinancials ? fallback.change : primary.change,
    );
  }

  /// Proses checkout POS: validasi stok -> kirim ke server / simpan lokal -> kurangi stok real-time.
  Future<CheckoutResult> submitCheckout({
    required List<CartItem> cartItems,
    required DiscountType globalDiscountType,
    required double globalDiscountValue,
    required double globalDiscountAmount,
    required double grossSubtotal,
    required double totalItemDiscount,
    required double subtotal,
    required double ppn,
    required double grandTotal,
    required PaymentMethod paymentMethod,
    required double cashPaid,
    String? transferReference,
    String? customerName,
  }) async {
    // 1. Validasi stok real-time sebelum transaksi dikirim.
    final stockValidation = _inventoryRepository.validateCartStock(cartItems);
    if (!stockValidation.isValid) {
      return CheckoutResult(
        isSuccess: false,
        message: stockValidation.errorMessage ?? 'Stok barang tidak mencukupi.',
      );
    }

    // 2. Validasi nominal pembayaran (bandingkan dalam satuan Rupiah bulat agar bebas galat floating-point).
    final roundedGrandTotal = grandTotal.roundToDouble();
    final effectivePaid =
        paymentMethod == PaymentMethod.cash ? cashPaid : roundedGrandTotal;
    if (paymentMethod == PaymentMethod.cash &&
        effectivePaid.round() < grandTotal.round()) {
      return const CheckoutResult(
        isSuccess: false,
        message: 'Nominal uang tunai kurang dari total tagihan.',
      );
    }

    final change = paymentMethod == PaymentMethod.cash
        ? (effectivePaid - roundedGrandTotal).clamp(0.0, double.infinity)
        : 0.0;

    final session = await _localStorage.loadSession();
    final cashierName = session?.name ?? 'Kasir Toko';
    final now = DateTime.now();
    final localId = now.millisecondsSinceEpoch;
    final generatedInvoice = _generateInvoiceNumber(now);

    final transactionItems =
        cartItems.map(TransactionItem.fromCartItem).toList();

    var draftTransaction = Transaction(
      id: localId,
      invoiceNumber: generatedInvoice,
      timestamp: now,
      cashierName: cashierName,
      customerName: customerName?.trim().isEmpty == true ? null : customerName?.trim(),
      items: transactionItems,
      grossSubtotal: grossSubtotal,
      totalItemDiscount: totalItemDiscount,
      globalDiscountType: globalDiscountType,
      globalDiscountValue: globalDiscountValue,
      globalDiscountAmount: globalDiscountAmount,
      subtotal: subtotal,
      ppn: ppn,
      grandTotal: grandTotal,
      paymentMethod: paymentMethod,
      transferReference: transferReference?.trim().isEmpty == true
          ? null
          : transferReference?.trim(),
      cashPaid: effectivePaid,
      change: change,
      status: 'Lunas',
      isSynced: !(session?.isLocalDemo ?? false),
    );

    final isDemoSession = session?.isLocalDemo ?? false;

    if (!isDemoSession) {
      try {
        final responseData = await _transactionService.createTransaction(
          transaction: draftTransaction,
        );

        final serverId = (responseData['id_transaksi'] as num?)?.toInt() ??
            (responseData['id'] as num?)?.toInt() ??
            draftTransaction.id;
        final serverInvoice = responseData['nomor_struk']?.toString() ??
            responseData['nomor_faktur']?.toString() ??
            responseData['invoice']?.toString() ??
            draftTransaction.invoiceNumber;

        draftTransaction = draftTransaction.copyWith(
          id: serverId,
          invoiceNumber: serverInvoice,
          isSynced: true,
        );

        await _localStorage.saveTransactionMetadata(draftTransaction);
        await _recordCompletedTransaction(draftTransaction);

        return CheckoutResult(
          isSuccess: true,
          message: 'Transaksi berhasil diselesaikan!',
          transaction: draftTransaction,
        );
      } on ApiHttpException catch (e) {
        return CheckoutResult(isSuccess: false, message: e.message);
      } on ApiNetworkException {
        // Lanjutkan penyimpanan lokal jika koneksi server terputus.
      }
    }

    final offlineTransaction = draftTransaction.copyWith(isSynced: false);
    _isOfflineFallback = true;
    await _recordCompletedTransaction(offlineTransaction);

    return CheckoutResult(
      isSuccess: true,
      message: 'Transaksi berhasil dicatat secara lokal (Offline).',
      transaction: offlineTransaction,
      isOfflineSaved: true,
    );
  }

  Future<Transaction?> fetchTransactionDetail(Transaction fallback) async {
    final metadataMap = await _localStorage.loadTransactionMetadataMap();
    final savedFallback = _lookupSavedTransaction(
      fallback,
      metadataMap: metadataMap,
      cachedById: {fallback.id: fallback},
      cachedByInv: {fallback.invoiceNumber: fallback},
    );
    final enrichedFallback = _mergeWithSavedMetadata(fallback, savedFallback);

    final session = await _localStorage.loadSession();
    if ((session?.isLocalDemo ?? false) || !fallback.isSynced) {
      return enrichedFallback;
    }

    try {
      final fetched = await _transactionService.fetchTransactionDetail(fallback.id);
      if (fetched != null) {
        final merged = _mergeWithSavedMetadata(fetched, enrichedFallback);
        await _localStorage.saveTransactionMetadata(merged);
        return merged;
      }
    } catch (_) {
      // Kembalikan fallback yang sudah diperkaya jika gagal mengambil detail server.
    }
    return enrichedFallback;
  }

  Future<void> _recordCompletedTransaction(Transaction completed) async {
    // 1. Simpan transaksi ke riwayat terstruktur & storage lokal.
    _transactions = _sortByNewest([completed, ..._transactions]);
    await _localStorage.saveTransactions(_transactions);

    // 2. Kurangi stok produk secara sinkron & real-time!
    await _inventoryRepository.deductStockSynchronously(completed.items);
  }

  String _generateInvoiceNumber(DateTime dt) {
    final datePart =
        '${dt.year}${dt.month.toString().padLeft(2, '0')}${dt.day.toString().padLeft(2, '0')}';
    final todayCount = _transactions
            .where(
              (t) =>
                  t.timestamp.year == dt.year &&
                  t.timestamp.month == dt.month &&
                  t.timestamp.day == dt.day,
            )
            .length +
        1;
    final seq = todayCount.toString().padLeft(4, '0');
    return 'INV/$datePart/$seq';
  }

  List<Transaction> _sortByNewest(List<Transaction> list) {
    final copy = List<Transaction>.from(list);
    copy.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return copy;
  }
}
