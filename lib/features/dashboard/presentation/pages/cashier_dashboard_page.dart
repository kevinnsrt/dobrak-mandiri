import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/app_state_view.dart';
import 'package:dobrak_mandiri_app/core/widgets/status_banner.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/widgets/adaptive_workspace_shell.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/pages/inventory_list_page.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/pages/pos_order_page.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/pages/sales_report_page.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/pages/transaction_history_page.dart';
import 'package:dobrak_mandiri_app/providers/auth_provider.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:dobrak_mandiri_app/providers/pos_provider.dart';
import 'package:dobrak_mandiri_app/providers/report_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Ruang kerja utama Kasir PT. Dobrak Mandiri dengan navigasi persisten & ringkasan shift real-time.
class CashierDashboardPage extends StatefulWidget {
  const CashierDashboardPage({super.key});

  @override
  State<CashierDashboardPage> createState() => _CashierDashboardPageState();
}

class _CashierDashboardPageState extends State<CashierDashboardPage> {
  int _tabIndex = 0;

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

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final session = context.watch<AuthProvider>().session;
    final inventory = context.watch<InventoryProvider>();
    final reportProvider = context.watch<ReportProvider>();
    final pos = Provider.of<PosProvider?>(context);
    final todayReport = reportProvider.todayReport;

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

    final homeView = RefreshIndicator(
      onRefresh: _refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selamat bertugas, ${session?.name ?? 'Kasir Toko'}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                          if (session?.email.isNotEmpty ?? false)
                            Text(
                              session!.email,
                              style: TextStyle(fontSize: 13, color: c.mutedInk),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.brandTint,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        session?.role.displayLabel ?? 'KASIR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: c.brandText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: AppTheme.motionDuration(context),
                  child: isInitialLoading
                      ? Card(
                          key: const ValueKey('cashier-loading'),
                          child: const AppLoadingView(
                            message: 'Memuat ringkasan shift kasir...',
                          ),
                        )
                      : Card(
                          key: const ValueKey('cashier-summary'),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ringkasan Shift Hari Ini',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: c.mutedInk,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    CurrencyFormatter.formatRupiah(
                                      todayReport.totalRevenue,
                                    ),
                                    style: AppTheme.tabular(
                                      TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        color: c.brandText,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Divider(height: 1, color: c.hairline),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 24,
                                  runSpacing: 10,
                                  children: [
                                    _ShiftStat(
                                      label: 'Transaksi Hari Ini',
                                      value:
                                          '${todayReport.totalTransactions} Struk',
                                      valueColor: c.ink,
                                    ),
                                    _ShiftStat(
                                      label: 'Produk Terjual',
                                      value:
                                          '${todayReport.totalItemsSold} Unit',
                                      valueColor: c.ink,
                                    ),
                                    _ShiftStat(
                                      label: 'Stok Menipis / Habis',
                                      value:
                                          '${inventory.lowStockCount + inventory.outOfStockCount} SKU',
                                      valueColor:
                                          (inventory.lowStockCount +
                                                      inventory
                                                          .outOfStockCount) >
                                                  0
                                              ? c.warning
                                              : c.brandText,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: c.brand,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  child: InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      setState(() => _tabIndex = 1);
                    },
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMd),
                            ),
                            child: Icon(
                              Icons.point_of_sale_outlined,
                              color: c.onBrand,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pesanan Baru',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: c.onBrand,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Buka kasir POS, atur diskon & buat faktur',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: c.onBrandMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward,
                            color: c.onBrand,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Akses Cepat',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.mutedInk,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      _QuickNavRow(
                        icon: Icons.inventory_2_outlined,
                        title: 'Cek Stok',
                        subtitle: 'Stok gudang real-time',
                        onTap: () => setState(() => _tabIndex = 2),
                      ),
                      Divider(height: 1, color: c.hairline),
                      _QuickNavRow(
                        icon: Icons.insert_chart_outlined_rounded,
                        title: 'Laporan',
                        subtitle: 'Rekap mingguan & bulanan',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const SalesReportPage(),
                            ),
                          );
                        },
                      ),
                      Divider(height: 1, color: c.hairline),
                      _QuickNavRow(
                        icon: Icons.receipt_long_outlined,
                        title: 'Riwayat',
                        subtitle: 'Arsip nota & faktur',
                        onTap: () => setState(() => _tabIndex = 3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return AdaptiveWorkspaceShell(
      brandTitle: 'Dashboard Kasir',
      selectedIndex: _tabIndex,
      onDestinationSelected: (index) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        setState(() => _tabIndex = index);
      },
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Sinkronkan Data',
          onPressed: _refreshAll,
        ),
        if (_tabIndex == 1 && pos != null && !pos.isCartEmpty)
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Kosongkan Keranjang',
            onPressed: pos.clearCart,
          ),
      ],
      destinations: [
        WorkspaceDestination(
          label: 'Beranda',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          pageTitle: 'Dashboard Kasir',
          body: homeView,
        ),
        const WorkspaceDestination(
          label: 'Kasir',
          icon: Icons.point_of_sale_outlined,
          selectedIcon: Icons.point_of_sale_rounded,
          pageTitle: 'Kasir & Pesanan Baru',
          body: PosOrderPage(embedded: true),
        ),
        const WorkspaceDestination(
          label: 'Stok',
          icon: Icons.inventory_2_outlined,
          selectedIcon: Icons.inventory_2_rounded,
          pageTitle: 'Manajemen Inventaris & Stok',
          body: InventoryListPage(embedded: true),
        ),
        const WorkspaceDestination(
          label: 'Riwayat',
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long_rounded,
          pageTitle: 'Riwayat Transaksi & Faktur',
          body: TransactionHistoryPage(embedded: true),
        ),
      ],
    );
  }
}

class _ShiftStat extends StatelessWidget {
  const _ShiftStat({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: c.mutedInk),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickNavRow extends StatelessWidget {
  const _QuickNavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: c.subtleBg,
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
        child: Icon(icon, size: 22, color: c.brandText),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: c.ink,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 13, color: c.mutedInk),
      ),
      trailing: Icon(Icons.chevron_right, color: c.mutedInk),
    );
  }
}
