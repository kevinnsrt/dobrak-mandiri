import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/app_state_view.dart';
import 'package:dobrak_mandiri_app/core/widgets/status_banner.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/cart_summary_panel.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/item_discount_dialog.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/payment_checkout_dialog.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/product_catalog_card.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:dobrak_mandiri_app/providers/pos_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Halaman Kasir / Point of Sale (POS) adaptif untuk HP, tablet, & mode gelap.
class PosOrderPage extends StatefulWidget {
  const PosOrderPage({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  State<PosOrderPage> createState() => _PosOrderPageState();
}

class _PosOrderPageState extends State<PosOrderPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  @override
  void initState() {
    super.initState();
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

  List<Product> _filterProducts(List<Product> products) {
    final query = _searchQuery.toLowerCase().trim();
    final selectedCatNormalized = _selectedCategory.trim().toLowerCase();
    return products.where((p) {
      final matchesSearch = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query) ||
          p.category.toLowerCase().contains(query);
      final matchesCat = selectedCatNormalized == 'semua' ||
          p.category.trim().toLowerCase() == selectedCatNormalized;
      return matchesSearch && matchesCat;
    }).toList();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = 'Semua';
    });
  }

  void _openCartSheet() {
    final c = context.palette;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.cardBg,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.92,
        ),
        child: CartSummaryPanel(
          isBottomSheet: true,
          onProceedCheckout: () {
            Navigator.pop(sheetContext);
            _openPaymentDialog();
          },
        ),
      ),
    );
  }

  void _openPaymentDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => const PaymentCheckoutDialog(),
    );
  }

  void _handleAddProduct(Product product) {
    final c = context.palette;
    final err = context.read<PosProvider>().addItem(product);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: c.danger,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildProductCard(Product product, PosProvider pos) {
    final cartItem = pos.cartItemForProduct(product.id);
    return ProductCatalogCard(
      product: product,
      cartItem: cartItem,
      onAdd: () => _handleAddProduct(product),
      onDecrease: () => pos.decreaseItem(product.id),
      onEditQtyAndDiscount: () {
        if (cartItem != null) {
          showDialog<void>(
            context: context,
            builder: (_) => ItemDiscountDialog(cartItem: cartItem),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final inventory = context.watch<InventoryProvider>();
    final pos = context.watch<PosProvider>();
    final categories = _buildCategories(inventory.products);
    if (!categories.any(
      (cat) => cat.trim().toLowerCase() == _selectedCategory.trim().toLowerCase(),
    )) {
      _selectedCategory = 'Semua';
    }
    final filteredProducts = _filterProducts(inventory.products);
    final hasActiveFilters =
        _searchQuery.trim().isNotEmpty || _selectedCategory != 'Semua';

    final bodyContent = SafeArea(
      top: !widget.embedded,
      bottom: !widget.embedded,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWideSplit = constraints.maxWidth >= 860;
          final isShortLandscape = constraints.maxHeight < 480;
          final catalogPaneWidth =
              isWideSplit ? constraints.maxWidth - 380 : constraints.maxWidth;
          final scaled14 = MediaQuery.textScalerOf(context).scale(14);
          final useTwoColumns = catalogPaneWidth >= 600 && scaled14 < 22;

          final headerWidgets = [
            if ((inventory.isOfflineFallback || inventory.hasError) &&
                inventory.statusMessage != null)
              StatusBanner(
                message: inventory.statusMessage!,
                isOfflineMode: inventory.isOfflineFallback,
                onRetry: () => inventory.loadProducts(),
              ),
            Container(
              padding: EdgeInsets.all(isShortLandscape ? 10 : 14),
              decoration: BoxDecoration(
                color: c.cardBg,
                border: Border(bottom: BorderSide(color: c.hairline)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      labelText: 'Cari Produk',
                      hintText: 'Nama barang, SKU, atau kategori...',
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
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categories.map((category) {
                        final selected = category == _selectedCategory;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            selectedColor: c.brand,
                            labelStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected ? c.onBrand : c.ink,
                            ),
                            showCheckmark: false,
                            onSelected: (_) {
                              setState(() => _selectedCategory = category);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ];

          final Widget emptyWidget = hasActiveFilters
              ? AppEmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'Produk tidak ditemukan',
                  subtitle:
                      'Tidak ada barang yang cocok dengan kata kunci atau kategori terpilih.',
                  actionLabel: 'Reset Filter',
                  onAction: _resetFilters,
                )
              : AppEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Katalog produk masih kosong',
                  subtitle:
                      'Belum ada produk tersedia. Muat ulang katalog stok untuk memulai transaksi.',
                  actionLabel: 'Muat Ulang',
                  onAction: () => inventory.loadProducts(),
                );

          final rowCount = useTwoColumns
              ? (filteredProducts.length / 2).ceil()
              : filteredProducts.length;

          Widget buildCatalogSliverList() {
            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (isShortLandscape)
                  SliverToBoxAdapter(
                    child: Column(children: headerWidgets),
                  ),
                if (inventory.isLoading && inventory.products.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: AppLoadingView(message: 'Memuat katalog produk...'),
                  )
                else if (filteredProducts.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: emptyWidget,
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(14),
                    sliver: SliverList.builder(
                      itemCount: rowCount,
                      itemBuilder: (context, rowIdx) {
                        if (!useTwoColumns) {
                          return _buildProductCard(
                            filteredProducts[rowIdx],
                            pos,
                          );
                        }
                        final firstIdx = rowIdx * 2;
                        final secondIdx = firstIdx + 1;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _buildProductCard(
                                    filteredProducts[firstIdx],
                                    pos,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: secondIdx < filteredProducts.length
                                      ? _buildProductCard(
                                          filteredProducts[secondIdx],
                                          pos,
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          }

          final catalogColumn = Column(
            children: [
              if (!isShortLandscape) ...headerWidgets,
              Expanded(
                child: RefreshIndicator(
                  onRefresh: inventory.loadProducts,
                  child: buildCatalogSliverList(),
                ),
              ),
              if (!isWideSplit && !pos.isCartEmpty)
                _MobileCartFooter(
                  totalItems: pos.totalItemCount,
                  grandTotal: pos.grandTotal,
                  totalDiscount:
                      pos.totalItemDiscount + pos.globalDiscountAmount,
                  isCompact: isShortLandscape,
                  onOpenDetails: _openCartSheet,
                  onCheckout: _openPaymentDialog,
                ),
            ],
          );

          if (isWideSplit) {
            return Row(
              children: [
                Expanded(child: catalogColumn),
                VerticalDivider(width: 1, color: c.hairline),
                SizedBox(
                  width: 380,
                  child: CartSummaryPanel(
                    onProceedCheckout: _openPaymentDialog,
                  ),
                ),
              ],
            );
          }

          return catalogColumn;
        },
      ),
    );

    if (widget.embedded) {
      return bodyContent;
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kasir & Pesanan Baru',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            Text(
              'Stok terhubung real-time dengan gudang',
              style: TextStyle(fontSize: 12, color: c.mutedInk),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang Stok',
            onPressed: () => inventory.loadProducts(),
          ),
          if (!pos.isCartEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Kosongkan Keranjang',
              onPressed: () => pos.clearCart(),
            ),
        ],
      ),
      body: bodyContent,
    );
  }
}

class _MobileCartFooter extends StatelessWidget {
  const _MobileCartFooter({
    required this.totalItems,
    required this.grandTotal,
    required this.totalDiscount,
    required this.onOpenDetails,
    required this.onCheckout,
    this.isCompact = false,
  });

  final int totalItems;
  final double grandTotal;
  final double totalDiscount;
  final VoidCallback onOpenDetails;
  final VoidCallback onCheckout;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: isCompact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: c.cardBg,
        border: Border(top: BorderSide(color: c.hairline)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onOpenDetails,
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Badge(
                          label: Text('$totalItems'),
                          backgroundColor: c.brand,
                          textColor: c.onBrand,
                          child: Icon(
                            Icons.shopping_bag_outlined,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total ($totalItems Item)'
                                '${totalDiscount > 0 ? ' • Hemat ${CurrencyFormatter.formatCompact(totalDiscount)}' : ''}',
                                style: AppTheme.tabular(
                                  TextStyle(fontSize: 12, color: c.mutedInk),
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatRupiah(grandTotal),
                                style: AppTheme.tabular(
                                  TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: c.brandText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Keranjang & Diskon',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.brandText,
                            ),
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_up, color: c.brandText),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: isCompact ? 6 : 10),
          SizedBox(
            width: double.infinity,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: isCompact ? 44 : 50),
              child: ElevatedButton.icon(
                onPressed: onCheckout,
                icon: const Icon(Icons.payments_outlined),
                label: Text(
                  'Proses Bayar (${CurrencyFormatter.formatRupiah(grandTotal)})',
                  textAlign: TextAlign.center,
                  style: AppTheme.tabular(
                    const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
