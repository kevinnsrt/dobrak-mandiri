import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/utils/date_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/app_state_view.dart';
import 'package:dobrak_mandiri_app/core/widgets/status_banner.dart';
import 'package:dobrak_mandiri_app/data/models/sales_report.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/widgets/adaptive_workspace_shell.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/pages/inventory_list_page.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/pages/sales_report_page.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/pages/transaction_history_page.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/widgets/report_date_picker.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/widgets/revenue_line_chart.dart';
import 'package:dobrak_mandiri_app/providers/auth_provider.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:dobrak_mandiri_app/providers/report_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Ruang kerja Owner / Manager PT. Dobrak Mandiri.
class OwnerDashboardPage extends StatefulWidget {
  const OwnerDashboardPage({super.key});

  @override
  State<OwnerDashboardPage> createState() => _OwnerDashboardPageState();
}

class _OwnerDashboardPageState extends State<OwnerDashboardPage> {
  int _tabIndex = 0;
  String _inventoryFilter = 'Semua Status';
  int _inventoryFilterVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAll();
    });
  }

  Future<void> _refreshAll() async {
    final inventory = context.read<InventoryProvider>();
    final report = context.read<ReportProvider>();
    await Future.wait([
      inventory.loadProducts(),
      report.loadTransactions(),
    ]);
  }

  void _openStockTab([String statusFilter = 'Semua Status']) {
    setState(() {
      _inventoryFilter = statusFilter;
      _inventoryFilterVersion++;
      _tabIndex = 3;
    });
  }

  Future<void> _selectDate(BuildContext context, ReportProvider report) async {
    if (report.selectedPeriod == ReportPeriod.custom) {
      final pickedRange = await pickCustomDateRange(
        context,
        initialRange: DateTimeRange(
          start: report.customStartDate,
          end: report.customEndDate,
        ),
      );
      if (pickedRange != null) {
        report.setCustomDateRange(pickedRange.start, pickedRange.end);
      }
      return;
    }

    final picked = await pickReportDate(
      context,
      period: report.selectedPeriod,
      initialDate: report.selectedDate,
    );
    if (picked != null) {
      report.setReferenceDate(picked);
    }
  }

  String _formatPeriodButtonLabel(ReportProvider report) {
    if (report.selectedPeriod == ReportPeriod.weekly) {
      final monday = weekMondayOf(report.selectedDate);
      final sunday = monday.add(const Duration(days: 6));
      return '${DateFormatter.formatDate(monday)} - ${DateFormatter.formatDate(sunday)}';
    }
    if (report.selectedPeriod == ReportPeriod.monthly) {
      return DateFormatter.formatMonthYear(report.selectedDate);
    }
    if (DateFormatter.isSameDay(report.customStartDate, report.customEndDate)) {
      return DateFormatter.formatDate(report.customStartDate);
    }
    return '${DateFormatter.formatDate(report.customStartDate)} - ${DateFormatter.formatDate(report.customEndDate)}';
  }

  void _showTeamAccessModal(BuildContext context) {
    final c = context.palette;
    final session = context.read<AuthProvider>().session;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hak Akses Peran Sistem POS',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Sesi Aktif: ${session?.name ?? 'Manager'} (${session?.role.displayLabel ?? 'MANAGER'})',
                style: TextStyle(fontSize: 13, color: c.mutedInk),
              ),
              const Divider(height: 22),
              _RoleTile(
                title: 'Kasir Toko',
                desc: 'Transaksi POS, Diskon, Pembayaran Manual, & Nota Faktur',
                tag: 'KASIR',
                color: c.brandText,
                bgColor: c.brandTint,
              ),
              _RoleTile(
                title: 'Staf Gudang / Inventaris',
                desc: 'Kelola Produk, Stok Masuk/Keluar, & Peringatan Menipis',
                tag: 'INVENTORY',
                color: c.warning,
                bgColor: c.warningBg,
              ),
              _RoleTile(
                title: 'Owner / Manager',
                desc: 'Monitoring Omset Periodik, Audit Transaksi & Stok',
                tag: 'MANAGER',
                color: c.ink,
                bgColor: c.subtleBg,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text('Tutup'),
                ),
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
    final session = context.watch<AuthProvider>().session;
    final inventory = context.watch<InventoryProvider>();
    final reportProvider = context.watch<ReportProvider>();
    final activeReport = reportProvider.currentReport;
    final monthReport = reportProvider.currentMonthReport;
    final lowItems = inventory.lowStockProducts;

    final isInitialLoading = (inventory.isLoading &&
            inventory.products.isEmpty) ||
        (reportProvider.isLoading && reportProvider.allTransactions.isEmpty);
    final bannerMessage = (inventory.isOfflineFallback || inventory.hasError)
        ? inventory.statusMessage
        : (reportProvider.isOfflineFallback || reportProvider.hasError)
            ? reportProvider.statusMessage
            : null;
    final isOfflineBanner =
        inventory.isOfflineFallback || reportProvider.isOfflineFallback;

    final kpiCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.brandTint,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(
                    Icons.payments_outlined,
                    color: c.brandText,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Omset Bulan Berjalan',
                        style: TextStyle(fontSize: 13, color: c.mutedInk),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.formatRupiah(
                            monthReport.totalRevenue,
                          ),
                          style: AppTheme.tabular(
                            TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: c.brandText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _KpiStat(
                    label: 'Transaksi Bulan Ini',
                    value: '${monthReport.totalTransactions} Struk',
                    color: c.ink,
                  ),
                ),
                Container(height: 28, width: 1, color: c.hairline),
                Expanded(
                  child: _KpiStat(
                    label: 'SKU Gudang',
                    value: '${inventory.totalSku} Item',
                    color: c.brandText,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final chartCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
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
                  'Grafik Tren Penjualan (${activeReport.period.label})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _selectDate(context, reportProvider),
                  icon: const Icon(Icons.calendar_today, size: 15),
                  label: Text(
                    _formatPeriodButtonLabel(reportProvider),
                    style: AppTheme.tabular(const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ReportPeriod.values.map((period) {
                final isSelected = activeReport.period == period;
                return ChoiceChip(
                  label: Text(period.label),
                  selected: isSelected,
                  selectedColor: c.brand,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? c.onBrand : c.ink,
                  ),
                  onSelected: (_) => reportProvider.setPeriod(period),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            RevenueLineChart(buckets: activeReport.chartBuckets),
          ],
        ),
      ),
    );

    final homeView = RefreshIndicator(
      onRefresh: _refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (bannerMessage != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    child: StatusBanner(
                      message: bannerMessage,
                      isOfflineMode: isOfflineBanner,
                      onRetry: _refreshAll,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session?.name ?? 'Manager Toko',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          'Ringkasan penjualan mingguan, bulanan & kontrol stok',
                          style: TextStyle(fontSize: 13, color: c.mutedInk),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _showTeamAccessModal(context),
                      icon: const Icon(Icons.people_alt_outlined, size: 18),
                      label: const Text('Tim & Akses'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: AppTheme.motionDuration(context),
                  child: isInitialLoading
                      ? Card(
                          key: const ValueKey('owner-loading'),
                          child: const AppLoadingView(
                            message: 'Memuat data omset & stok toko...',
                          ),
                        )
                      : LayoutBuilder(
                          key: const ValueKey('owner-content'),
                          builder: (context, constraints) {
                            if (constraints.maxWidth >= 840) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 4, child: kpiCard),
                                  const SizedBox(width: 16),
                                  Expanded(flex: 6, child: chartCard),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                kpiCard,
                                const SizedBox(height: 16),
                                chartCard,
                              ],
                            );
                          },
                        ),
                ),
                if (lowItems.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Peringatan Stok Menipis (${lowItems.length} Item)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.warning,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openStockTab('Stok Menipis'),
                        child: const Text('Kelola Stok'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...lowItems.take(3).map(
                        (item) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          color: c.warningBg,
                          child: ListTile(
                            onTap: () => _openStockTab('Stok Menipis'),
                            leading: Icon(
                              Icons.warning_amber_rounded,
                              color: c.warning,
                            ),
                            title: Text(
                              item.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                            subtitle: Text(
                              'Klik untuk periksa di Daftar Stok',
                              style: TextStyle(
                                fontSize: 12,
                                color: c.mutedInk,
                              ),
                            ),
                            trailing: Text(
                              'Sisa: ${item.stock} ${item.unit}',
                              style: AppTheme.tabular(
                                TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: c.danger,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return AdaptiveWorkspaceShell(
      brandTitle: 'Manager Dashboard',
      selectedIndex: _tabIndex,
      onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Muat Ulang Data',
          onPressed: _refreshAll,
        ),
      ],
      destinations: [
        WorkspaceDestination(
          label: 'Beranda',
          icon: Icons.space_dashboard_outlined,
          selectedIcon: Icons.space_dashboard,
          pageTitle: 'Manager Dashboard',
          body: homeView,
        ),
        const WorkspaceDestination(
          label: 'Laporan',
          icon: Icons.bar_chart_outlined,
          selectedIcon: Icons.bar_chart_rounded,
          pageTitle: 'Laporan Penjualan & Keuangan',
          body: SalesReportPage(embedded: true),
        ),
        const WorkspaceDestination(
          label: 'Riwayat',
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long_rounded,
          pageTitle: 'Riwayat Transaksi & Faktur',
          body: TransactionHistoryPage(embedded: true),
        ),
        WorkspaceDestination(
          label: 'Stok',
          icon: Icons.inventory_2_outlined,
          selectedIcon: Icons.inventory_2,
          pageTitle: 'Manajemen Inventaris & Stok',
          body: InventoryListPage(
            key: ValueKey('owner-inv-$_inventoryFilterVersion'),
            embedded: true,
            initialStatusFilter: _inventoryFilter,
          ),
        ),
      ],
    );
  }
}

class _KpiStat extends StatelessWidget {
  const _KpiStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Column(
      children: [
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: c.mutedInk),
        ),
      ],
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.title,
    required this.desc,
    required this.tag,
    required this.color,
    required this.bgColor,
  });

  final String title;
  final String desc;
  final String tag;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: bgColor,
            child: Text(
              title[0],
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: c.ink,
                  ),
                ),
                Text(
                  desc,
                  style: TextStyle(fontSize: 12, color: c.mutedInk),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Text(
              tag,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
