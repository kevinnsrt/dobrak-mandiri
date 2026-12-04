import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/status_banner.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:dobrak_mandiri_app/data/models/user_session.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/product_detail_sheet.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/product_form_dialog.dart';
import 'package:dobrak_mandiri_app/providers/auth_provider.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Halaman Manajemen & Pencarian Stok Terstruktur (Modul B).
class InventoryListPage extends StatefulWidget {
  const InventoryListPage({
    super.key,
    this.initialStatusFilter = 'Semua Status',
  });

  final String initialStatusFilter;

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

  @override
  Widget build(BuildContext context) {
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

    Widget buildCategoryDropdown() => DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Kategori',
            contentPadding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
          ),
          items: categories
              .map(
                (c) => DropdownMenuItem(
                  value: c,
                  child: Text(c, overflow: TextOverflow.ellipsis),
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
            contentPadding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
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
            contentPadding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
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
            contentPadding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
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
      appBar: AppBar(
        title: const Text(
          'Manajemen Inventaris & Stok',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Barang'),
            )
          : null,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final useTwoRowStat =
                isLargeText && constraints.maxWidth < 460;
            final useSingleColumnFilters =
                isLargeText && constraints.maxWidth < 420;
            final useWideFilterRow =
                !isLargeText && constraints.maxWidth >= 680;

            final statBoxes = [
              _StatSummaryBox(
                title: 'Total SKU',
                value: '${inventory.totalSku}',
                color: AppTheme.primaryGreen,
                bgColor: AppTheme.lightGreenBg,
              ),
              _StatSummaryBox(
                title: 'Total Unit',
                value: '${inventory.totalUnits}',
                color: AppTheme.infoBlue,
                bgColor: const Color(0xFFE3F2FD),
              ),
              _StatSummaryBox(
                title: 'Menipis',
                value: '${inventory.lowStockCount}',
                color: AppTheme.warningOrange,
                bgColor: Colors.orange.shade50,
              ),
              _StatSummaryBox(
                title: 'Habis',
                value: '${inventory.outOfStockCount}',
                color: Colors.red.shade700,
                bgColor: Colors.red.shade50,
              ),
            ];

            return RefreshIndicator(
              onRefresh: inventory.loadProducts,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (inventory.isOfflineFallback &&
                      inventory.statusMessage != null)
                    SliverToBoxAdapter(
                      child: StatusBanner(
                        message: inventory.statusMessage!,
                        isOfflineMode: true,
                        onRetry: () => inventory.loadProducts(),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                      color: Colors.white,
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
                                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                      color: Colors.white,
                      child: Column(
                        children: [
                          TextField(
                            controller: _searchController,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText: 'Cari nama barang atau kode SKU...',
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppTheme.primaryGreen,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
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
                  if (inventory.isLoading)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (items.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(height: 40),
                          Icon(Icons.inventory, size: 56, color: Colors.grey),
                          SizedBox(height: 10),
                          Text(
                            'Tidak ada barang sesuai filter',
                            style: TextStyle(color: Colors.grey),
                          ),
                          SizedBox(height: 40),
                        ],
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
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final Color badgeBg;
                          final Color badgeFg;
                          if (item.isOutOfStock) {
                            badgeBg = Colors.red.shade50;
                            badgeFg = Colors.red.shade700;
                          } else if (item.isLowStock) {
                            badgeBg = Colors.orange.shade50;
                            badgeFg = AppTheme.warningOrange;
                          } else {
                            badgeBg = AppTheme.lightGreenBg;
                            badgeFg = AppTheme.primaryGreen;
                          }

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                showModalBottomSheet<void>(
                                  context: context,
                                  isScrollControlled: true,
                                  useSafeArea: true,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(24),
                                    ),
                                  ),
                                  builder: (_) =>
                                      ProductDetailSheet(product: item),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppTheme.lightGreenBg,
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        item.categoryIcon,
                                        color: AppTheme.primaryGreen,
                                        size: 26,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${item.sku} • ${item.category} • ${CurrencyFormatter.formatRupiah(item.price)}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.location_on_outlined,
                                                size: 13,
                                                color: Colors.grey.shade600,
                                              ),
                                              const SizedBox(width: 2),
                                              Expanded(
                                                child: Text(
                                                  item.location,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey.shade600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${item.stock} ${item.unit}',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: badgeFg,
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
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            item.stockStatusLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }
}