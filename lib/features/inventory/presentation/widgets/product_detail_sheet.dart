import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:dobrak_mandiri_app/data/models/user_session.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/product_form_dialog.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/stock_adjustment_dialog.dart';
import 'package:dobrak_mandiri_app/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Bottom sheet detail produk gudang beserta aksi restock, pengeluaran, & edit (khusus Inventory).
class ProductDetailSheet extends StatelessWidget {
  const ProductDetailSheet({
    super.key,
    required this.product,
  });

  final Product product;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final role = context.watch<AuthProvider>().session?.role;
    final canManageStock = role == UserRole.inventory;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.brandTint,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(
                    product.categoryIcon,
                    color: c.brandText,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        'Kode SKU: ${product.sku}',
                        style: AppTheme.tabular(
                          TextStyle(fontSize: 12, color: c.mutedInk),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _InfoRow('Kategori Barang', product.category),
            _InfoRow(
              'Harga Jual Satuan',
              '${CurrencyFormatter.formatRupiah(product.price)} / ${product.unit}',
            ),
            _InfoRow('Kuantitas Stok', '${product.stock} ${product.unit}'),
            _InfoRow(
              'Batas Stok Minimum',
              '${product.minStock} ${product.unit}',
            ),
            _InfoRow('Lokasi Penyimpanan', product.location),
            if (canManageStock) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        showDialog<void>(
                          context: context,
                          builder: (_) => StockAdjustmentDialog(
                            isStockIn: true,
                            initialProduct: product,
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_box_outlined, size: 18),
                      label: const Text('Restock'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        showDialog<void>(
                          context: context,
                          builder: (_) => StockAdjustmentDialog(
                            isStockIn: false,
                            initialProduct: product,
                          ),
                        );
                      },
                      icon: const Icon(Icons.outbox_outlined, size: 18),
                      label: const Text('Keluar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.warning,
                        side: BorderSide(color: c.warning, width: 1.2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    showDialog<void>(
                      context: context,
                      builder: (_) =>
                          ProductFormDialog(existingProduct: product),
                    );
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit Data Produk & Harga'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: c.mutedInk, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTheme.tabular(
                TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: c.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
