import 'package:dobrak_mandiri_app/data/models/sales_report.dart';
import 'package:dobrak_mandiri_app/data/models/transaction.dart';
import 'package:dobrak_mandiri_app/data/repositories/transaction_repository.dart';
import 'package:flutter/foundation.dart';

/// Provider laporan penjualan mingguan/bulanan/kustom & riwayat transaksi real-time.
class ReportProvider extends ChangeNotifier {
  ReportProvider({required TransactionRepository transactionRepository})
      : _repository = transactionRepository;

  final TransactionRepository _repository;

  bool _isLoading = false;
  bool _hasError = false;
  String? _statusMessage;
  ReportPeriod _selectedPeriod = ReportPeriod.weekly;
  DateTime _selectedDate = DateTime.now();
  DateTime _customStartDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day - 6,
  );
  DateTime _customEndDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  List<Transaction> get allTransactions => _repository.transactions;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  bool get isOfflineFallback => _repository.isOfflineFallback;
  String? get statusMessage => _statusMessage ?? _repository.lastSyncMessage;
  ReportPeriod get selectedPeriod => _selectedPeriod;
  DateTime get selectedDate => _selectedDate;
  DateTime get customStartDate => _customStartDate;
  DateTime get customEndDate => _customEndDate;

  /// Laporan dinamis sesuai periode (`Mingguan`, `Bulanan`, `Kustom`) & tanggal terpilih.
  SalesReport get currentReport => SalesReport.fromTransactions(
        allTransactions: allTransactions,
        period: _selectedPeriod,
        referenceDate: _selectedDate,
        customStartDate: _customStartDate,
        customEndDate: _customEndDate,
      );

  /// Ringkasan hari ini secara real-time (untuk dashboard kasir & ringkasan cepat).
  SalesReport get todayReport {
    final now = DateTime.now();
    return SalesReport.fromTransactions(
      allTransactions: allTransactions,
      period: ReportPeriod.custom,
      referenceDate: now,
      customStartDate: now,
      customEndDate: now,
    );
  }

  /// Ringkasan bulan berjalan secara real-time.
  SalesReport get currentMonthReport => SalesReport.fromTransactions(
        allTransactions: allTransactions,
        period: ReportPeriod.monthly,
        referenceDate: DateTime.now(),
      );

  Future<void> loadTransactions() async {
    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      final result = await _repository.loadTransactions();
      _hasError = !result.isSuccess;
      _statusMessage = result.isSuccess && !result.isOfflineMode
          ? null
          : result.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setPeriod(ReportPeriod period) {
    if (_selectedPeriod == period) return;
    _selectedPeriod = period;
    notifyListeners();
  }

  void setReferenceDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  void setCustomDateRange(DateTime start, DateTime end) {
    final normStart = DateTime(start.year, start.month, start.day);
    final normEnd = DateTime(end.year, end.month, end.day);
    if (normStart.isAfter(normEnd)) {
      _customStartDate = normEnd;
      _customEndDate = normStart;
    } else {
      _customStartDate = normStart;
      _customEndDate = normEnd;
    }
    _selectedPeriod = ReportPeriod.custom;
    notifyListeners();
  }

  Future<Transaction?> fetchTransactionDetail(Transaction trx) {
    return _repository.fetchTransactionDetail(trx);
  }

  /// Dipanggil setelah transaksi POS baru selesai agar riwayat & grafik langsung terbarui.
  void notifyTransactionsSynchronized() {
    notifyListeners();
  }
}
