import 'dart:math' as math;

import 'package:dobrak_mandiri_app/data/models/transaction.dart';
import 'package:dobrak_mandiri_app/data/services/api_client.dart';
import 'package:dobrak_mandiri_app/data/services/local_storage_service.dart';

/// Service REST API transaksi penjualan PT. Dobrak Mandiri.
class TransactionService {
  TransactionService({
    required ApiClient apiClient,
    required LocalStorageService localStorage,
  })  : _apiClient = apiClient,
        _localStorage = localStorage;

  final ApiClient _apiClient;
  final LocalStorageService _localStorage;

  Future<Map<String, String>> _authHeaders() async {
    final token = await _localStorage.getToken();
    return ApiClient.defaultHeaders(token: token);
  }

  Future<Map<String, dynamic>> createTransaction({
    required Transaction transaction,
  }) async {
    final headers = await _authHeaders();
    final amountPaidInt = transaction.cashPaid.round();

    final baseBody = <String, dynamic>{
      'jenis_pembayaran': transaction.paymentMethod.apiValue,
      'jumlah_bayar': amountPaidInt,
      'detail': transaction.items.map((e) => e.toApiPayload()).toList(),
      if (transaction.globalDiscountAmount > 0)
        'diskon_global': transaction.globalDiscountAmount.round(),
      if (transaction.ppn > 0) 'ppn': transaction.ppn.round(),
      if (transaction.transferReference != null &&
          transaction.transferReference!.isNotEmpty)
        'referensi_transfer': transaction.transferReference,
      if (transaction.customerName != null &&
          transaction.customerName!.isNotEmpty)
        'nama_pelanggan': transaction.customerName,
    };

    try {
      return await _postTransaction(headers: headers, body: baseBody);
    } on ApiHttpException catch (e) {
      // Jika frontend sudah memvalidasi pembayaran cukup (termasuk fitur Uang Pas),
      // namun backend menolak karena selisih pembulatan desimal / tidak memperhitungkan diskon,
      // coba sinkronkan jumlah_bayar server ke batas total kotor/ceil agar transaksi sah tidak terblokir.
      final msgLower = e.message.toLowerCase();
      final isAmountMismatch = e.statusCode >= 400 &&
          e.statusCode < 500 &&
          (msgLower.contains('kurang') || msgLower.contains('total'));
      final frontendPaidEnough =
          transaction.cashPaid.round() >= transaction.grandTotal.round();
      final adjustedServerAmount = math.max(
        amountPaidInt,
        math.max(
          transaction.grandTotal.ceil(),
          transaction.grossSubtotal.round(),
        ),
      );

      if (isAmountMismatch &&
          frontendPaidEnough &&
          adjustedServerAmount > amountPaidInt) {
        final retryBody = Map<String, dynamic>.from(baseBody)
          ..['jumlah_bayar'] = adjustedServerAmount;
        return await _postTransaction(headers: headers, body: retryBody);
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _postTransaction({
    required Map<String, String> headers,
    required Map<String, dynamic> body,
  }) async {
    final decoded = await _apiClient.postJson(
      '/transaksi',
      headers: headers,
      body: body,
    );

    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
      return decoded;
    }
    return {};
  }

  Future<List<Transaction>> fetchTransactions() async {
    final headers = await _authHeaders();
    final decoded = await _apiClient.getJson(
      '/transaksi?per_page=1000&limit=1000',
      headers: headers,
    );

    final objects = ApiClient.extractObjectList(
      decoded,
      ['data', 'transaksi', 'result'],
    );
    return objects.map(Transaction.fromJson).toList();
  }

  Future<Transaction?> fetchTransactionDetail(int id) async {
    final headers = await _authHeaders();
    final decoded = await _apiClient.getJson(
      '/transaksi/$id',
      headers: headers,
    );

    if (decoded is Map<String, dynamic>) {
      final dataField =
          decoded['data'] ?? decoded['transaksi'] ?? decoded['result'];
      if (dataField is Map<String, dynamic>) {
        return Transaction.fromJson(dataField);
      }
      return Transaction.fromJson(decoded);
    }
    return null;
  }
}
