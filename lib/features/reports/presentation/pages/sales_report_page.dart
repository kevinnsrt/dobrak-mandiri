import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/utils/date_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/app_state_view.dart';
import 'package:dobrak_mandiri_app/core/widgets/status_banner.dart';
import 'package:dobrak_mandiri_app/data/models/sales_report.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/widgets/report_date_picker.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/widgets/revenue_line_chart.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/widgets/transaction_detail_sheet.dart';
import 'package:dobrak_mandiri_app/providers/report_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Halaman Rekapitulasi Laporan Penjualan & Keuangan Mingguan/Bulanan/Kustom.
class SalesReportPage extends StatefulWidget {
  const SalesReportPage({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage> {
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

  Future<void> _pickReferenceDate(
    BuildContext context,
    ReportProvider provider,
  ) async {
    if (provider.selectedPeriod == ReportPeriod.custom) {
      final pickedRange = await pickCustomDateRange(
        context,
        initialRange: DateTimeRange(
          start: provider.customStartDate,
          end: provider.customEndDate,
        ),
      );
      if (pickedRange != null) {
        provider.setCustomDateRange(pickedRange.start, pickedRange.end);
      }
      return;
    }

    final picked = await pickReportDate(
      context,
      period: provider.selectedPeriod,
      initialDate: provider.selectedDate,
    );
    if (picked != null) {
      provider.setReferenceDate(picked);
    }
  }

  String _periodTitle(SalesReport report) {
    switch (report.period) {
      case ReportPeriod.weekly:
        final monday = weekMondayOf(report.referenceDate);
        final sunday = monday.add(const Duration(days: 6));
        return '${DateFormatter.formatDate(monday)} - ${DateFormatter.formatDate(sunday)}';
      case ReportPeriod.monthly:
        return DateFormatter.formatMonthYear(report.referenceDate);
      case ReportPeriod.custom:
        final start = report.customStartDate ?? report.referenceDate;
        final end = report.customEndDate ?? start;
        if (DateFormatter.isSameDay(start, end)) {
          return DateFormatter.formatDate(start);
        }
        return '${DateFormatter.formatDate(start)} - ${DateFormatter.formatDate(end)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final reportProvider = context.watch<ReportProvider>();
    final report = reportProvider.currentReport;
    final isInitialLoading =
        reportProvider.isLoading && reportProvider.allTransactions.isEmpty;

    final bodyContent = SafeArea(
      top: !widget.embedded,
      bottom: !widget.embedded,
      child: RefreshIndicator(
        onRefresh: reportProvider.loadTransactions,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if ((reportProvider.isOfflineFallback ||
                            reportProvider.hasError) &&
                        reportProvider.statusMessage != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        child: StatusBanner(
                          message: reportProvider.statusMessage!,
                          isOfflineMode: reportProvider.isOfflineFallback,
                          onRetry: reportProvider.loadTransactions,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Text(
                                  'Periode Rekapitulasi',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _pickReferenceDate(context, reportProvider),
                                  icon: const Icon(
                                    Icons.calendar_today,
                                    size: 15,
                                  ),
                                  label: Text(
                                    _periodTitle(report),
                                    style: AppTheme.tabular(
                                      const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: ReportPeriod.values.map((period) {
                                final isSelected = report.period == period;
                                return ChoiceChip(
                                  label: Text(period.label),
                                  selected: isSelected,
                                  selectedColor: c.brand,
                                  showCheckmark: false,
                                  labelStyle: TextStyle(
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected ? c.onBrand : c.ink,
                                  ),
                                  onSelected: (_) =>
                                      reportProvider.setPeriod(period),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedSwitcher(
                      duration: AppTheme.motionDuration(context),
                      child: isInitialLoading
                          ? Card(
                              key: const ValueKey('report-loading'),
                              child: const AppLoadingView(
                                message: 'Memuat data rekapitulasi penjualan...',
                              ),
                            )
                          : Column(
                              key: const ValueKey('report-content'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: c.brand,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusLg,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Total Pendapatan (${report.period.label})',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: c.onBrandMuted,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.22),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppTheme.radiusSm,
                                              ),
                                            ),
                                            child: Text(
                                              reportProvider.isOfflineFallback
                                                  ? 'Data Lokal'
                                                  : 'Real-Time',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: c.onBrand,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      if (reportProvider.isLoading)
                                        LinearProgressIndicator(
                                          color: c.onBrand,
                                          backgroundColor: Colors.black26,
                                        )
                                      else
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            CurrencyFormatter.formatRupiah(
                                              report.totalRevenue,
                                            ),
                                            style: AppTheme.tabular(
                                              TextStyle(
                                                fontSize: 28,
                                                fontWeight: FontWeight.w800,
                                                color: c.onBrand,
                                              ),
                                            ),
                                          ),
                                        ),
                                      const Divider(
                                        color: Colors.white24,
                                        height: 24,
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: _HeaderMetric(
                                              'Transaksi',
                                              '${report.totalTransactions} TRX',
                                            ),
                                          ),
                                          Expanded(
                                            child: _HeaderMetric(
                                              'Volume Terjual',
                                              '${report.totalItemsSold} Unit',
                                            ),
                                          ),
                                          Expanded(
                                            child: _HeaderMetric(
                                              'Rata-rata',
                                              CurrencyFormatter.formatCompact(
                                                report.averageTransactionValue,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (report.totalDiscount > 0) ...[
                                        const SizedBox(height: 10),
                                        Text(
                                          'Total Diskon Diberikan: ${CurrencyFormatter.formatRupiah(report.totalDiscount)}',
                                          style: AppTheme.tabular(
                                            TextStyle(
                                              fontSize: 12,
                                              color: c.onBrandMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Grafik Tren Penjualan (${report.period.label})',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: c.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _periodTitle(report),
                                          style: AppTheme.tabular(
                                            TextStyle(
                                              fontSize: 12,
                                              color: c.mutedInk,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        RevenueLineChart(
                                          buckets: report.chartBuckets,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Rekap Metode Pembayaran Manual',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: c.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        _PaymentBreakdownBar(
                                          label: 'Tunai',
                                          ratio: report.cashRatio,
                                          amount: report.cashTotal,
                                          color: c.brandText,
                                        ),
                                        const SizedBox(height: 12),
                                        _PaymentBreakdownBar(
                                          label: 'Transfer Manual',
                                          ratio: report.manualTransferRatio,
                                          amount: report.manualTransferTotal,
                                          color: c.warning,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Produk Terlaris Periode Ini',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: c.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        if (report.topProducts.isEmpty)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            child: Text(
                                              'Belum ada penjualan tercatat pada periode ${_periodTitle(report)}.',
                                              style:
                                                  TextStyle(color: c.mutedInk),
                                            ),
                                          )
                                        else
                                          ...report.topProducts
                                              .asMap()
                                              .entries
                                              .map((entry) {
                                            final idx = entry.key;
                                            final item = entry.value;
                                            return ListTile(
                                              contentPadding: EdgeInsets.zero,
                                              leading: CircleAvatar(
                                                radius: 15,
                                                backgroundColor: idx == 0
                                                    ? c.brand
                                                    : c.subtleBg,
                                                child: Text(
                                                  '${idx + 1}',
                                                  style: AppTheme.tabular(
                                                    TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: idx == 0
                                                          ? c.onBrand
                                                          : c.ink,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              title: Text(
                                                item.name,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: c.ink,
                                                ),
                                              ),
                                              subtitle: Text(
                                                '${item.qtySold} Unit Terjual',
                                                style: AppTheme.tabular(
                                                  TextStyle(color: c.mutedInk),
                                                ),
                                              ),
                                              trailing: Text(
                                                CurrencyFormatter.formatRupiah(
                                                  item.revenue,
                                                ),
                                                style: AppTheme.tabular(
                                                  TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    color: c.brandText,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Ringkasan Transaksi (${report.transactions.length})',
                                          style: AppTheme.tabular(
                                            TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: c.ink,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        if (report.transactions.isEmpty)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            child: Text(
                                              'Belum ada transaksi pada periode ${_periodTitle(report)}.',
                                              style:
                                                  TextStyle(color: c.mutedInk),
                                            ),
                                          )
                                        else
                                          ...report.transactions.take(15).map(
                                                (trx) => ListTile(
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  onTap: () {
                                                    showModalBottomSheet<void>(
                                                      context: context,
                                                      isScrollControlled: true,
                                                      useSafeArea: true,
                                                      builder: (_) =>
                                                          TransactionDetailSheet(
                                                        transaction: trx,
                                                      ),
                                                    );
                                                  },
                                                  title: Text(
                                                    trx.invoiceNumber,
                                                    style: AppTheme.tabular(
                                                      TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: c.ink,
                                                      ),
                                                    ),
                                                  ),
                                                  subtitle: Text(
                                                    '${DateFormatter.formatDateTime(trx.timestamp)} • ${trx.paymentMethod.label} • ${trx.totalItemQuantity} Unit',
                                                    style: AppTheme.tabular(
                                                      TextStyle(
                                                        fontSize: 12,
                                                        color: c.mutedInk,
                                                      ),
                                                    ),
                                                  ),
                                                  trailing: Text(
                                                    CurrencyFormatter
                                                        .formatRupiah(
                                                      trx.grandTotal,
                                                    ),
                                                    style: AppTheme.tabular(
                                                      TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: c.brandText,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.embedded) {
      return bodyContent;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Laporan Penjualan & Keuangan',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang Laporan',
            onPressed: () => reportProvider.loadTransactions(),
          ),
        ],
      ),
      body: bodyContent,
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  const _HeaderMetric(this.title, this.value);

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 11, color: c.onBrandMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: c.onBrand,
            ),
          ),
        ),
      ],
    );
  }
}

class _PaymentBreakdownBar extends StatelessWidget {
  const _PaymentBreakdownBar({
    required this.label,
    required this.ratio,
    required this.amount,
    required this.color,
  });

  final String label;
  final double ratio;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final pct = (ratio * 100).toStringAsFixed(0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                '$label ($pct%)',
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                CurrencyFormatter.formatRupiah(amount),
                textAlign: TextAlign.end,
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: c.subtleBg,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
