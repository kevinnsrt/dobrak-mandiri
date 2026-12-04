import 'package:dobrak_mandiri_app/core/constants/app_constants.dart';
import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/widgets/app_state_view.dart';
import 'package:dobrak_mandiri_app/core/widgets/status_banner.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/widgets/adaptive_workspace_shell.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/pages/inventory_list_page.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/product_form_dialog.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/stock_adjustment_dialog.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Ruang kerja Pengelola Inventaris / Gudang PT. Dobrak Mandiri.
class InventoryDashboardPage extends StatefulWidget {
  const InventoryDashboardPage({super.key});

  @override
  State<InventoryDashboardPage> createState() => _InventoryDashboardPageState();
}

class _InventoryDashboardPageState extends State<InventoryDashboardPage> {
  int _tabIndex = 0;
  String _inventoryStatusFilter = 'Semua Status';
  int _filterVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventoryProvider>().loadProducts();
    });
  }

  void _openInventoryTab([String statusFilter = 'Semua Status']) {
    setState(() {
      _inventoryStatusFilter = statusFilter;
      _filterVersion++;
      _tabIndex = 1;
    });
  }

  void _openStockInChooser() {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pilih Jenis Barang Masuk',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  showDialog<void>(
                    context: context,
                    builder: (_) => const StockAdjustmentDialog(isStockIn: true),
                  );
                },
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Restock Barang yang Sudah Ada'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  showDialog<void>(
                    context: context,
                    builder: (_) => const ProductFormDialog(),
                  );
                },
                icon: const Icon(Icons.new_label_outlined),
                label: const Text('Daftarkan Produk Baru'),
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
    final inventory = context.watch<InventoryProvider>();
    final alertProducts = inventory.products
        .where((p) => p.isLowStock || p.isOutOfStock)
        .toList();
    final isInitialLoading =
        inventory.isLoading && inventory.products.isEmpty;

    final Map<String, int> skuPerCategory = {};
    final Map<String, int> unitsPerCategory = {};
    for (final p in inventory.products) {
      skuPerCategory[p.category] = (skuPerCategory[p.category] ?? 0) + 1;
      unitsPerCategory[p.category] =
          (unitsPerCategory[p.category] ?? 0) + p.stock;
    }
    final categories = skuPerCategory.keys.toList()..sort();

    final homeView = RefreshIndicator(
      onRefresh: inventory.loadProducts,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if ((inventory.isOfflineFallback || inventory.hasError) &&
                    inventory.statusMessage != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    child: StatusBanner(
                      message: inventory.statusMessage!,
                      isOfflineMode: inventory.isOfflineFallback,
                      onRetry: inventory.loadProducts,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                AnimatedSwitcher(
                  duration: AppTheme.motionDuration(context),
                  child: isInitialLoading
                      ? Card(
                          key: const ValueKey('inv-loading'),
                          child: const AppLoadingView(
                            message: 'Memuat data inventaris gudang...',
                          ),
                        )
                      : Card(
                          key: const ValueKey('inv-summary'),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppConstants.storeAddress,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.mutedInk,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Total SKU: ${inventory.totalSku} Item',
                                  style: AppTheme.tabular(
                                    TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${inventory.totalUnits} total unit tersimpan di gudang',
                                  style: AppTheme.tabular(
                                    TextStyle(fontSize: 13, color: c.mutedInk),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Divider(height: 1, color: c.hairline),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.radiusMd,
                                        ),
                                        onTap: () =>
                                            _openInventoryTab('Stok Menipis'),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                            horizontal: 6,
                                          ),
                                          child: _MetricTile(
                                            label: 'Stok Menipis',
                                            value:
                                                '${inventory.lowStockCount} Item',
                                            color: c.warning,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      height: 32,
                                      width: 1,
                                      color: c.hairline,
                                    ),
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.radiusMd,
                                        ),
                                        onTap: () =>
                                            _openInventoryTab('Stok Habis'),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                            horizontal: 6,
                                          ),
                                          child: _MetricTile(
                                            label: 'Stok Habis',
                                            value:
                                                '${inventory.outOfStockCount} Item',
                                            color: c.danger,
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
                ),
                const SizedBox(height: 16),
                Text(
                  'Aksi Mutasi Stok',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.mutedInk,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _openStockInChooser,
                      icon: const Icon(Icons.add_box_outlined),
                      label: const Text('Barang Masuk'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (_) =>
                              const StockAdjustmentDialog(isStockIn: false),
                        );
                      },
                      icon: const Icon(Icons.outbox_outlined),
                      label: const Text('Barang Keluar'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openInventoryTab(),
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: const Text('Daftar Barang'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Peringatan Stok Menipis & Habis',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _openInventoryTab('Stok Menipis'),
                      child: const Text('Lihat Semua'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (inventory.isLoading && inventory.products.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(),
                  ),
                if (!isInitialLoading && alertProducts.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Semua stok barang dalam kondisi aman.',
                        style: TextStyle(color: c.mutedInk),
                      ),
                    ),
                  )
                else if (!isInitialLoading)
                  ...alertProducts.take(6).map(
                        (item) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () {
                              showDialog<void>(
                                context: context,
                                builder: (_) => StockAdjustmentDialog(
                                  isStockIn: true,
                                  initialProduct: item,
                                ),
                              );
                            },
                            leading: CircleAvatar(
                              backgroundColor: item.isOutOfStock
                                  ? c.dangerBg
                                  : c.warningBg,
                              child: Icon(
                                Icons.warning_amber_rounded,
                                color:
                                    item.isOutOfStock ? c.danger : c.warning,
                              ),
                            ),
                            title: Text(
                              item.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                            subtitle: Text(
                              '${item.category} • Min: ${item.minStock} ${item.unit}',
                              style: AppTheme.tabular(
                                TextStyle(fontSize: 12, color: c.mutedInk),
                              ),
                            ),
                            trailing: Text(
                              '${item.stock} ${item.unit}',
                              style: AppTheme.tabular(
                                TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: item.isOutOfStock
                                      ? c.danger
                                      : c.warning,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );

    final categoryView = RefreshIndicator(
      onRefresh: inventory.loadProducts,
      child: categories.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 60),
                AppEmptyState(
                  icon: Icons.category_outlined,
                  title: 'Belum ada data kategori produk',
                  subtitle:
                      'Tambahkan produk baru atau muat ulang katalog untuk melihat distribusi kategori.',
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: categories.length,
              itemBuilder: (_, idx) {
                final cat = categories[idx];
                final skuCount = skuPerCategory[cat] ?? 0;
                final unitCount = unitsPerCategory[cat] ?? 0;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: c.brandTint,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSm),
                          ),
                          child: Icon(
                            Icons.category_outlined,
                            color: c.brandText,
                          ),
                        ),
                        title: Text(
                          cat,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        subtitle: Text(
                          '$skuCount SKU terdaftar',
                          style: AppTheme.tabular(
                            TextStyle(fontSize: 12, color: c.mutedInk),
                          ),
                        ),
                        trailing: Text(
                          '$unitCount Unit',
                          style: AppTheme.tabular(
                            TextStyle(
                              fontWeight: FontWeight.w700,
                              color: c.brandText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );

    return AdaptiveWorkspaceShell(
      brandTitle: 'Pengelola Inventaris',
      selectedIndex: _tabIndex,
      onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Muat Ulang Stok',
          onPressed: inventory.loadProducts,
        ),
      ],
      destinations: [
        WorkspaceDestination(
          label: 'Beranda',
          icon: Icons.warehouse_outlined,
          selectedIcon: Icons.warehouse,
          pageTitle: 'Pengelola Inventaris',
          body: homeView,
        ),
        WorkspaceDestination(
          label: 'Daftar Stok',
          icon: Icons.inventory_2_outlined,
          selectedIcon: Icons.inventory_2,
          pageTitle: 'Manajemen Inventaris & Stok',
          body: InventoryListPage(
            key: ValueKey('inv-tab-$_filterVersion'),
            embedded: true,
            initialStatusFilter: _inventoryStatusFilter,
          ),
        ),
        WorkspaceDestination(
          label: 'Kategori',
          icon: Icons.category_outlined,
          selectedIcon: Icons.category,
          pageTitle: 'Distribusi Kategori Barang',
          body: categoryView,
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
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
              fontSize: 16,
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
