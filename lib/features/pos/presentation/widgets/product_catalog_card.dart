import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:flutter/material.dart';

/// Kartu produk untuk katalog kasir POS dengan target sentuh >= 44px & angka tabular.
class ProductCatalogCard extends StatelessWidget {
  const ProductCatalogCard({
    super.key,
    required this.product,
    required this.cartItem,
    required this.onAdd,
    required this.onDecrease,
    required this.onEditQtyAndDiscount,
  });

  final Product product;
  final CartItem? cartItem;
  final VoidCallback onAdd;
  final VoidCallback onDecrease;
  final VoidCallback onEditQtyAndDiscount;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final qty = cartItem?.quantity ?? 0;
    final hasDiscount = (cartItem?.discountAmount ?? 0) > 0;
    final isOut = product.isOutOfStock;
    final isLow = product.isLowStock;
    final isLargeText = MediaQuery.textScalerOf(context).scale(14) >= 20;

    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.name,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'SKU: ${product.sku} • Stok: ${product.stock} ${product.unit}',
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 12,
              fontWeight: isOut || isLow ? FontWeight.w600 : FontWeight.w500,
              color: isOut
                  ? c.danger
                  : (isLow ? c.warning : c.mutedInk),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${CurrencyFormatter.formatRupiah(product.price)} / ${product.unit}',
              style: AppTheme.tabular(
                TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.brandText,
                ),
              ),
            ),
            if (hasDiscount)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: c.warningBg,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Text(
                  'Diskon -${CurrencyFormatter.formatRupiah(cartItem!.discountAmount)}',
                  style: AppTheme.tabular(
                    TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.warning,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );

    final Widget actionWidget;
    if (isOut) {
      actionWidget = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: c.dangerBg,
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
        child: Text(
          'Habis',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: c.danger,
          ),
        ),
      );
    } else if (qty == 0) {
      actionWidget = ElevatedButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Pilih'),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(90, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      );
    } else {
      actionWidget = Column(
        crossAxisAlignment:
            isLargeText ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Container(
            decoration: BoxDecoration(
              color: c.brandTint,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: c.borderSubtle, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 18),
                  color: c.brandText,
                  tooltip: 'Kurangi',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: onDecrease,
                ),
                InkWell(
                  onTap: onEditQtyAndDiscount,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 44,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '$qty',
                          style: AppTheme.tabular(
                            TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: c.brandText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  color: c.brandText,
                  tooltip: 'Tambah',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: onAdd,
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          TextButton(
            onPressed: onEditQtyAndDiscount,
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Text(
              'Atur Qty / Diskon',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: c.brandText,
              ),
            ),
          ),
        ],
      );
    }

    final leadingIcon = Container(
      width: isLargeText ? 46 : 50,
      height: isLargeText ? 46 : 50,
      decoration: BoxDecoration(
        color: isOut ? c.dangerBg : c.brandTint,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Icon(
        product.categoryIcon,
        color: isOut ? c.danger : c.brandText,
        size: isLargeText ? 24 : 26,
      ),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        side: BorderSide(
          color: qty > 0 ? c.brandText : c.hairline,
          width: qty > 0 ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: isLargeText
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      leadingIcon,
                      const SizedBox(width: 12),
                      Expanded(child: infoColumn),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: actionWidget,
                  ),
                ],
              )
            : Row(
                children: [
                  leadingIcon,
                  const SizedBox(width: 12),
                  Expanded(child: infoColumn),
                  const SizedBox(width: 8),
                  actionWidget,
                ],
              ),
      ),
    );
  }
}
