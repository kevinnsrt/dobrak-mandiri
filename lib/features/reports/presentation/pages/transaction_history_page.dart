import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/utils/date_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/app_state_view.dart';
import 'package:dobrak_mandiri_app/core/widgets/status_banner.dart';
import 'package:dobrak_mandiri_app/data/models/transaction.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/widgets/transaction_detail_sheet.dart';
import 'package:dobrak_mandiri_app/providers/report_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Halaman Riwayat Transaksi & Arsip Nota/Faktur Terstruktur.
class TransactionHistoryPage extends StatefulWidget {
  const TransactionHistoryPage({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _methodFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final reportProvider = context.read<ReportProvider>();
      if (reportProvider.allTransactions.isEmpty) {
        reportProvider.loadTransactions();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Transaction> _filterTransactions(List<Transaction> list) {
    final query = _searchQuery.toLowerCase().trim();
    return list.where((trx) {
      final matchesSearch = query.isEmpty ||
          trx.invoiceNumber.toLowerCase().contains(query) ||
          trx.cashierName.toLowerCase().contains(query) ||
          (trx.customerName ?? '').toLowerCase().contains(query);
      final matchesMethod = _methodFilter == 'Semua' ||
          trx.paymentMethod.label == _methodFilter;
      return matchesSearch && matchesMethod;
    }).toList();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _methodFilter = 'Semua';
    });
  }

  Future<void> _openDetail(BuildContext context, Transaction trx) async {
    final reportProvider = context.read<ReportProvider>();
    final fresh = await reportProvider.fetchTransactionDetail(trx);
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TransactionDetailSheet(transaction: fresh ?? trx),
    );
  }

  Widget _buildTransactionCard(BuildContext context, Transaction trx) {
    final c = context.palette;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        onTap: () => _openDetail(context, trx),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      trx.invoiceNumber,
                      style: AppTheme.tabular(
                        TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: trx.isCancelled ? c.dangerBg : c.brandTint,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      trx.isSynced ? trx.status : '${trx.status} (Lokal)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: trx.isCancelled ? c.danger : c.brandText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${DateFormatter.formatDateTime(trx.timestamp)} • Kasir: ${trx.cashierName}',
                style: AppTheme.tabular(
                  TextStyle(fontSize: 12, color: c.mutedInk),
                ),
              ),
              Divider(height: 18, color: c.hairline),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.subtleBg,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSm),
                          ),
                          child: Text(
                            trx.paymentMethod.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                        Text(
                          '${trx.totalItemQuantity} Unit',
                          style: AppTheme.tabular(
                            TextStyle(fontSize: 12, color: c.mutedInk),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      CurrencyFormatter.formatRupiah(trx.grandTotal),
                      textAlign: TextAlign.end,
                      style: AppTheme.tabular(
                        TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: c.brandText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final reportProvider = context.watch<ReportProvider>();
    final transactions = _filterTransactions(reportProvider.allTransactions);
    final hasActiveFilters =
        _searchQuery.trim().isNotEmpty || _methodFilter != 'Semua';
    final isLargeText = MediaQuery.textScalerOf(context).scale(14) >= 20;

    final bodyContent = SafeArea(
      top: !widget.embedded,
      bottom: !widget.embedded,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useTwoColumns = !isLargeText && constraints.maxWidth >= 760;
          final rowCount = useTwoColumns
              ? (transactions.length / 2).ceil()
              : transactions.length;

          return Column(
            children: [
              if ((reportProvider.isOfflineFallback ||
                      reportProvider.hasError) &&
                  reportProvider.statusMessage != null)
                StatusBanner(
                  message: reportProvider.statusMessage!,
                  isOfflineMode: reportProvider.isOfflineFallback,
                  onRetry: () => reportProvider.loadTransactions(),
                ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.cardBg,
                  border: Border(bottom: BorderSide(color: c.hairline)),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          decoration: InputDecoration(
                            labelText: 'Cari Transaksi',
                            hintText: 'No. Faktur, kasir, atau pelanggan...',
                            prefixIcon: Icon(Icons.search, color: c.brandText),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Hapus pencarian',
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: ['Semua', 'Tunai', 'Transfer Manual']
                                .map((method) {
                              final isSelected = _methodFilter == method;
                              return ChoiceChip(
                                label: Text(method),
                                selected: isSelected,
                                selectedColor: c.brand,
                                showCheckmark: false,
                                labelStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected ? c.onBrand : c.ink,
                                ),
                                onSelected: (_) =>
                                    setState(() => _methodFilter = method),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: reportProvider.loadTransactions,
                  child: reportProvider.isLoading &&
                          reportProvider.allTransactions.isEmpty
                      ? const AppLoadingView(
                          message: 'Memuat riwayat transaksi...',
                        )
                      : transactions.isEmpty
                          ? ListView(
                              children: [
                                const SizedBox(height: 40),
                                hasActiveFilters
                                    ? AppEmptyState(
                                        icon: Icons.filter_alt_off_outlined,
                                        title: 'Transaksi tidak ditemukan',
                                        subtitle:
                                            'Tidak ada arsip nota yang cocok dengan kata kunci atau metode bayar terpilih.',
                                        actionLabel: 'Reset Filter',
                                        onAction: _resetFilters,
                                      )
                                    : AppEmptyState(
                                        icon: Icons.receipt_long_outlined,
                                        title: 'Belum ada riwayat transaksi',
                                        subtitle:
                                            'Transaksi POS yang telah dibayar akan muncul otomatis di daftar arsip ini.',
                                        actionLabel: 'Muat Ulang',
                                        onAction: () =>
                                            reportProvider.loadTransactions(),
                                      ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(14),
                              itemCount: rowCount,
                              itemBuilder: (context, rowIdx) {
                                if (!useTwoColumns) {
                                  return Center(
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 960),
                                      child: _buildTransactionCard(
                                        context,
                                        transactions[rowIdx],
                                      ),
                                    ),
                                  );
                                }
                                final firstIdx = rowIdx * 2;
                                final secondIdx = firstIdx + 1;
                                return Center(
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 1080),
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: IntrinsicHeight(
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(
                                              child: _buildTransactionCard(
                                                context,
                                                transactions[firstIdx],
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child:
                                                  secondIdx < transactions.length
                                                      ? _buildTransactionCard(
                                                          context,
                                                          transactions[
                                                              secondIdx],
                                                        )
                                                      : const SizedBox.shrink(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (widget.embedded) {
      return bodyContent;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Riwayat Transaksi & Faktur',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang Riwayat',
            onPressed: () => reportProvider.loadTransactions(),
          ),
        ],
      ),
      body: bodyContent,
    );
  }
}
