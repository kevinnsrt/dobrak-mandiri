import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/app_state_view.dart';
import 'package:dobrak_mandiri_app/core/widgets/status_banner.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:dobrak_mandiri_app/data/models/user_session.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/product_detail_sheet.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/product_form_dialog.dart';
import 'package:dobrak_mandiri_app/providers/auth_provider.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Halaman Manajemen Inventaris & Stok Barang Toko PT. Dobrak Mandiri.
class InventoryListPage extends StatefulWidget {
  const InventoryListPage({
    super.key,
    this.initialStatusFilter = 'Semua Status',
    this.embedded = false,
  });

  final String initialStatusFilter;
  final bool embedded;

  @override
  State<InventoryListPage> createState() => _InventoryListPageState();
}

class _InventoryListPageState extends State<InventoryListPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  String _selectedLocation = 'Semua Lokasi';
  late String _selectedStatus;
  String _sortBy = 'Nama A-Z';

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatusFilter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final inventory = context.read<InventoryProvider>();
      if (inventory.products.isEmpty) {
        inventory.loadProducts();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _buildCategories(List<Product> products) {
    final set = <String>{'Semua'};
    for (final p in products) {
      set.add(p.category);
    }
    return set.toList();
  }

  List<String> _buildLocations(List<Product> products) {
    final set = <String>{'Semua Lokasi'};
    for (final p in products) {
      if (p.location.trim().isNotEmpty) {
        set.add(p.location.trim());
      }
    }
    return set.toList();
  }

  List<Product> _filterAndSort(List<Product> products) {
    final query = _searchQuery.toLowerCase().trim();
    final filtered = products.where((item) {
      final matchesSearch = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.sku.toLowerCase().contains(query);
      final matchesCategory =
          _selectedCategory == 'Semua' || item.category == _selectedCategory;
      final matchesLocation = _selectedLocation == 'Semua Lokasi' ||
          item.location.trim() == _selectedLocation;

      final matchesStatus = switch (_selectedStatus) {
        'Stok Menipis' => item.isLowStock,
        'Stok Habis' => item.isOutOfStock,
        'Stok Aman' => item.isSafeStock,
        _ => true,
      };

      return matchesSearch &&
          matchesCategory &&
          matchesLocation &&
          matchesStatus;
    }).toList();

    switch (_sortBy) {
      case 'Stok Terendah':
        filtered.sort((a, b) => a.stock.compareTo(b.stock));
      case 'Stok Tertinggi':
        filtered.sort((a, b) => b.stock.compareTo(a.stock));
      case 'Harga Tertinggi':
        filtered.sort((a, b) => b.price.compareTo(a.price));
      default:
        filtered.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    }
    return filtered;
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = 'Semua';
      _selectedLocation = 'Semua Lokasi';
      _selectedStatus = 'Semua Status';
      _sortBy = 'Nama A-Z';
    });
  }

  Widget _buildProductCard(BuildContext context, Product item) {
    final c = context.palette;
    final Color badgeBg;
    final Color badgeFg;
    if (item.isOutOfStock) {
      badgeBg = c.dangerBg;
      badgeFg = c.danger;
    } else if (item.isLowStock) {
      badgeBg = c.warningBg;
      badgeFg = c.warning;
    } else {
      badgeBg = c.brandTint;
      badgeFg = c.brandText;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        onTap: () {
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => ProductDetailSheet(product: item),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(
                  item.categoryIcon,
                  color: badgeFg,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.sku} • ${item.category}',
                      style: AppTheme.tabular(
                        TextStyle(fontSize: 12, color: c.mutedInk),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.formatRupiah(item.price),
                      style: AppTheme.tabular(
                        TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: c.brandText,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: c.mutedInk,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            item.location,
                            style: TextStyle(fontSize: 12, color: c.mutedInk),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${item.stock} ${item.unit}',
                    style: AppTheme.tabular(
                      TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      item.stockStatusLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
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
    final inventory = context.watch<InventoryProvider>();
    final auth = context.watch<AuthProvider>();
    final canAddProduct = auth.session?.role == UserRole.inventory;
    final isLargeText = MediaQuery.textScalerOf(context).scale(14) >= 20;

    final categories = _buildCategories(inventory.products);
    if (!categories.contains(_selectedCategory)) {
      _selectedCategory = 'Semua';
    }
    final locations = _buildLocations(inventory.products);
    if (!locations.contains(_selectedLocation)) {
      _selectedLocation = 'Semua Lokasi';
    }
    final items = _filterAndSort(inventory.products);
    final hasActiveFilters = _searchQuery.trim().isNotEmpty ||
        _selectedCategory != 'Semua' ||
        _selectedLocation != 'Semua Lokasi' ||
        _selectedStatus != 'Semua Status';

    Widget buildCategoryDropdown() => DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Kategori',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: categories
              .map(
                (cat) => DropdownMenuItem(
                  value: cat,
                  child: Text(cat, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _selectedCategory = v);
          },
        );

    Widget buildLocationDropdown() => DropdownButtonFormField<String>(
          initialValue: _selectedLocation,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Lokasi',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: locations
              .map(
                (loc) => DropdownMenuItem(
                  value: loc,
                  child: Text(loc, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _selectedLocation = v);
          },
        );

    Widget buildStatusDropdown() => DropdownButtonFormField<String>(
          initialValue: _selectedStatus,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Status',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: const [
            'Semua Status',
            'Stok Aman',
            'Stok Menipis',
            'Stok Habis',
          ]
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _selectedStatus = v);
          },
        );

    Widget buildSortDropdown() => DropdownButtonFormField<String>(
          initialValue: _sortBy,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Urutkan',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: const [
            'Nama A-Z',
            'Stok Terendah',
            'Stok Tertinggi',
            'Harga Tertinggi',
          ]
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _sortBy = v);
          },
        );

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(
                'Manajemen Inventaris & Stok',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Muat Ulang Stok',
                  onPressed: () => inventory.loadProducts(),
                ),
              ],
            ),
      floatingActionButton: canAddProduct
          ? FloatingActionButton.extended(
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (_) => const ProductFormDialog(),
                );
              },
              backgroundColor: c.brand,
              foregroundColor: c.onBrand,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Barang'),
            )
          : null,
      body: SafeArea(
        top: !widget.embedded,
        bottom: !widget.embedded,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final useTwoRowStat = isLargeText && constraints.maxWidth < 460;
            final useSingleColumnFilters =
                isLargeText && constraints.maxWidth < 420;
            final useWideFilterRow =
                !isLargeText && constraints.maxWidth >= 680;
            final useTwoColList =
                !isLargeText && constraints.maxWidth >= 760;

            final statBoxes = [
              _StatSummaryBox(
                title: 'Total SKU',
                value: '${inventory.totalSku}',
                color: c.brandText,
                bgColor: c.brandTint,
              ),
              _StatSummaryBox(
                title: 'Total Unit',
                value: '${inventory.totalUnits}',
                color: c.ink,
                bgColor: c.subtleBg,
              ),
              _StatSummaryBox(
                title: 'Menipis',
                value: '${inventory.lowStockCount}',
                color: c.warning,
                bgColor: c.warningBg,
              ),
              _StatSummaryBox(
                title: 'Habis',
                value: '${inventory.outOfStockCount}',
                color: c.danger,
                bgColor: c.dangerBg,
              ),
            ];

            final rowCount =
                useTwoColList ? (items.length / 2).ceil() : items.length;

            return RefreshIndicator(
              onRefresh: inventory.loadProducts,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if ((inventory.isOfflineFallback || inventory.hasError) &&
                      inventory.statusMessage != null)
                    SliverToBoxAdapter(
                      child: StatusBanner(
                        message: inventory.statusMessage!,
                        isOfflineMode: inventory.isOfflineFallback,
                        onRetry: () => inventory.loadProducts(),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                      color: c.cardBg,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1080),
                          child: useTwoRowStat
                              ? Column(
                                  children: [
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(child: statBoxes[0]),
                                          const SizedBox(width: 8),
                                          Expanded(child: statBoxes[1]),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(child: statBoxes[2]),
                                          const SizedBox(width: 8),
                                          Expanded(child: statBoxes[3]),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: statBoxes[0]),
                                      const SizedBox(width: 8),
                                      Expanded(child: statBoxes[1]),
                                      const SizedBox(width: 8),
                                      Expanded(child: statBoxes[2]),
                                      const SizedBox(width: 8),
                                      Expanded(child: statBoxes[3]),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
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
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v),
                                decoration: InputDecoration(
                                  labelText: 'Cari Inventaris',
                                  hintText: 'Cari nama barang atau kode SKU...',
                                  prefixIcon: Icon(
                                    Icons.search,
                                    color: c.brandText,
                                  ),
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
                              if (useSingleColumnFilters) ...[
                                buildCategoryDropdown(),
                                const SizedBox(height: 8),
                                buildLocationDropdown(),
                                const SizedBox(height: 8),
                                buildStatusDropdown(),
                                const SizedBox(height: 8),
                                buildSortDropdown(),
                              ] else if (useWideFilterRow)
                                Row(
                                  children: [
                                    Expanded(child: buildCategoryDropdown()),
                                    const SizedBox(width: 8),
                                    Expanded(child: buildLocationDropdown()),
                                    const SizedBox(width: 8),
                                    Expanded(child: buildStatusDropdown()),
                                    const SizedBox(width: 8),
                                    Expanded(child: buildSortDropdown()),
                                  ],
                                )
                              else ...[
                                Row(
                                  children: [
                                    Expanded(child: buildCategoryDropdown()),
                                    const SizedBox(width: 8),
                                    Expanded(child: buildLocationDropdown()),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(child: buildStatusDropdown()),
                                    const SizedBox(width: 8),
                                    Expanded(child: buildSortDropdown()),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (inventory.isLoading && inventory.products.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: AppLoadingView(
                        message: 'Memuat daftar inventaris...',
                      ),
                    )
                  else if (items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: hasActiveFilters
                          ? AppEmptyState(
                              icon: Icons.filter_list_off_outlined,
                              title: 'Tidak ada barang sesuai filter',
                              subtitle:
                                  'Ubah kata kunci pencarian atau pilih ulang lokasi, kategori, dan status.',
                              actionLabel: 'Reset Filter',
                              onAction: _resetFilters,
                            )
                          : AppEmptyState(
                              icon: Icons.inventory_2_outlined,
                              title: 'Belum ada barang terdaftar',
                              subtitle:
                                  'Data stok gudang masih kosong. Muat ulang untuk memeriksa pembaruan server.',
                              actionLabel: 'Muat Ulang',
                              onAction: () => inventory.loadProducts(),
                            ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        12,
                        14,
                        canAddProduct ? 96 : 24,
                      ),
                      sliver: SliverList.builder(
                        itemCount: rowCount,
                        itemBuilder: (context, rowIdx) {
                          if (!useTwoColList) {
                            return Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 1080),
                                child: _buildProductCard(
                                  context,
                                  items[rowIdx],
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
                                padding: const EdgeInsets.only(bottom: 10),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: _buildProductCard(
                                          context,
                                          items[firstIdx],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: secondIdx < items.length
                                            ? _buildProductCard(
                                                context,
                                                items[secondIdx],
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
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatSummaryBox extends StatelessWidget {
  const _StatSummaryBox({
    required this.title,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  final String title;
  final String value;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: c.hairline, width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTheme.tabular(
                TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: c.mutedInk),
          ),
        ],
      ),
    );
  }
}
