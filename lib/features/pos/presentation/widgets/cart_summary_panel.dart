import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/app_state_view.dart';
import 'package:dobrak_mandiri_app/core/widgets/overlay_toast.dart';
import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/item_discount_dialog.dart';
import 'package:dobrak_mandiri_app/providers/pos_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Panel isi keranjang kasir yang responsif di bottom sheet (HP) maupun split-panel (tablet).
class CartSummaryPanel extends StatelessWidget {
  const CartSummaryPanel({
    super.key,
    required this.onProceedCheckout,
    this.isBottomSheet = false,
  });

  final VoidCallback onProceedCheckout;
  final bool isBottomSheet;

  Future<void> _showGlobalDiscountDialog(
    BuildContext context,
    PosProvider pos,
  ) async {
    DiscountType selectedType = pos.globalDiscountType;
    final controller = TextEditingController(
      text: pos.globalDiscountValue > 0
          ? pos.globalDiscountValue.toStringAsFixed(0)
          : '',
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final c = context.palette;
          final rawValue =
              double.tryParse(controller.text.replaceAll('.', '').trim()) ?? 0;
          String? liveError;
          if (selectedType == DiscountType.percent && rawValue > 100) {
            liveError = 'Persentase diskon tidak boleh melebihi 100%.';
          } else if (selectedType == DiscountType.nominal &&
              rawValue > pos.subtotalAfterItemDiscount) {
            liveError =
                'Nominal diskon tidak boleh melebihi subtotal (${CurrencyFormatter.formatRupiah(pos.subtotalAfterItemDiscount)}).';
          }

          void submitDiscount() {
            if (liveError != null) return;
            pos.setGlobalDiscount(type: selectedType, value: rawValue);
            Navigator.pop(dialogContext);
          }

          return AlertDialog(
            title: const Text('Atur Diskon Global'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Berlaku pada subtotal setelah diskon item (${CurrencyFormatter.formatRupiah(pos.subtotalAfterItemDiscount)}).',
                      style: AppTheme.tabular(
                        TextStyle(fontSize: 13, color: c.mutedInk),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<DiscountType>(
                        showSelectedIcon: false,
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return c.brandTint;
                            }
                            return null;
                          }),
                          foregroundColor: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return c.brandText;
                            }
                            return c.ink;
                          }),
                        ),
                        segments: const [
                          ButtonSegment(
                            value: DiscountType.nominal,
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Nominal (Rp)',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                          ButtonSegment(
                            value: DiscountType.percent,
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Persen (%)',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                        ],
                        selected: {selectedType},
                        onSelectionChanged: (s) {
                          setDialogState(() {
                            selectedType = s.first;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => submitDiscount(),
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: selectedType == DiscountType.percent
                            ? 'Persentase Diskon (%)'
                            : 'Nominal Diskon (Rp)',
                        hintText: '0',
                        errorText: liveError,
                        errorMaxLines: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  pos.setGlobalDiscount(type: DiscountType.nominal, value: 0);
                  Navigator.pop(dialogContext);
                },
                style: TextButton.styleFrom(foregroundColor: c.danger),
                child: const Text('Hapus Diskon'),
              ),
              ElevatedButton(
                onPressed: submitDiscount,
                child: const Text('Terapkan'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final pos = context.watch<PosProvider>();

    Widget buildHeader() {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Keranjang (${pos.totalItemCount} Item)',
              style: AppTheme.tabular(
                TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
          ),
          if (!pos.isCartEmpty)
            TextButton.icon(
              onPressed: () {
                pos.clearCart();
                if (isBottomSheet) Navigator.pop(context);
              },
              style: TextButton.styleFrom(foregroundColor: c.danger),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Kosongkan'),
            ),
          if (isBottomSheet)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Tutup',
              onPressed: () => Navigator.pop(context),
            ),
        ],
      );
    }

    Widget buildEmptyState() {
      return const AppEmptyState(
        icon: Icons.shopping_cart_outlined,
        title: 'Belum ada barang dipilih',
        subtitle: 'Pilih barang dari katalog di samping untuk membuat pesanan baru.',
      );
    }

    Widget buildItemList({required bool shrinkWrap}) {
      return ListView.separated(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        itemCount: pos.cartItems.length,
        separatorBuilder: (_, __) => Divider(height: 12, color: c.hairline),
        itemBuilder: (context, index) {
          final item = pos.cartItems[index];
          return _CartItemRow(
            item: item,
            onDecrease: () {
              pos.decreaseItem(item.product.id);
              if (isBottomSheet && pos.isCartEmpty) {
                Navigator.pop(context);
              }
            },
            onIncrease: () {
              final err = pos.addItem(item.product);
              if (err != null) {
                showOverlayToast(context, err, isError: true);
              }
            },
            onRemove: () {
              pos.removeItem(item.product.id);
              if (isBottomSheet && pos.isCartEmpty) {
                Navigator.pop(context);
              }
            },
            onEdit: () {
              showDialog<void>(
                context: context,
                builder: (_) => ItemDiscountDialog(cartItem: item),
              );
            },
          );
        },
      );
    }

    List<Widget> buildSummaryFooter() {
      if (pos.isCartEmpty) return const [];
      return [
        Divider(color: c.hairline),
        _BreakdownRow(
          'Subtotal Kotor',
          CurrencyFormatter.formatRupiah(pos.grossSubtotal),
        ),
        if (pos.totalItemDiscount > 0)
          _BreakdownRow(
            'Diskon Item',
            '-${CurrencyFormatter.formatRupiah(pos.totalItemDiscount)}',
            valueColor: c.warning,
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: TextButton.icon(
                onPressed: () => _showGlobalDiscountDialog(context, pos),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(48, 44),
                ),
                icon: Icon(
                  Icons.local_offer_outlined,
                  size: 16,
                  color: c.brandText,
                ),
                label: Text(
                  pos.globalDiscountAmount > 0
                      ? 'Ubah Diskon Global'
                      : '+ Diskon Global',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.brandText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              pos.globalDiscountAmount > 0
                  ? '-${CurrencyFormatter.formatRupiah(pos.globalDiscountAmount)}'
                  : 'Rp 0',
              style: AppTheme.tabular(
                TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: pos.globalDiscountAmount > 0
                      ? c.warning
                      : c.mutedInk,
                ),
              ),
            ),
          ],
        ),
        InkWell(
          onTap: () => pos.togglePpn(!pos.includePpn),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: pos.includePpn,
                        activeColor: c.brand,
                        onChanged: (val) => pos.togglePpn(val ?? true),
                      ),
                      Flexible(
                        child: Text(
                          'PPN (11%)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  CurrencyFormatter.formatRupiah(pos.ppnAmount),
                  style: AppTheme.tabular(
                    TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.brandTint,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Total Bayar',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: c.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  CurrencyFormatter.formatRupiah(pos.grandTotal),
                  textAlign: TextAlign.end,
                  style: AppTheme.tabular(
                    TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: c.brandText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: ElevatedButton.icon(
              onPressed: onProceedCheckout,
              icon: const Icon(Icons.payments_outlined),
              label: const Text(
                'Proses Pembayaran',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
        ),
      ];
    }

    return Container(
      color: c.cardBg,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final useUnifiedScroll = constraints.maxHeight < 520;

            if (useUnifiedScroll) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isBottomSheet) ...[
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
                      const SizedBox(height: 12),
                    ],
                    buildHeader(),
                    Divider(color: c.hairline),
                    if (pos.isCartEmpty)
                      buildEmptyState()
                    else
                      buildItemList(shrinkWrap: true),
                    ...buildSummaryFooter(),
                  ],
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isBottomSheet) ...[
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
                    const SizedBox(height: 12),
                  ],
                  buildHeader(),
                  Divider(color: c.hairline),
                  Expanded(
                    child: pos.isCartEmpty
                        ? buildEmptyState()
                        : buildItemList(shrinkWrap: false),
                  ),
                  ...buildSummaryFooter(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CartItemRow extends StatelessWidget {
  const _CartItemRow({
    required this.item,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
    required this.onEdit,
  });

  final CartItem item;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onRemove;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final p = item.product;
    final isLargeText = MediaQuery.textScalerOf(context).scale(14) >= 20;

    final info = InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${CurrencyFormatter.formatRupiah(p.price)} x ${item.quantity} ${p.unit}',
              style: AppTheme.tabular(
                TextStyle(fontSize: 12, color: c.mutedInk),
              ),
            ),
            if (item.discountAmount > 0)
              Text(
                'Diskon: -${CurrencyFormatter.formatRupiah(item.discountAmount)}',
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 12,
                    color: c.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 2),
            Text(
              CurrencyFormatter.formatRupiah(item.netSubtotal),
              style: AppTheme.tabular(
                TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: c.brandText,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final controls = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.edit_outlined, size: 18),
          tooltip: 'Ubah Qty / Diskon',
          onPressed: onEdit,
        ),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline, size: 20),
          tooltip: 'Kurangi jumlah',
          onPressed: onDecrease,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            '${item.quantity}',
            style: AppTheme.tabular(
              TextStyle(fontWeight: FontWeight.w700, color: c.ink),
            ),
          ),
        ),
        IconButton(
          icon: Icon(
            Icons.add_circle_outline,
            size: 20,
            color: c.brandText,
          ),
          tooltip: 'Tambah jumlah',
          onPressed: onIncrease,
        ),
        IconButton(
          icon: Icon(Icons.close, size: 18, color: c.danger),
          tooltip: 'Hapus item',
          onPressed: onRemove,
        ),
      ],
    );

    if (isLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          info,
          const SizedBox(height: 4),
          Align(alignment: Alignment.centerRight, child: controls),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: info),
        controls,
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: c.mutedInk),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTheme.tabular(
                TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? c.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
