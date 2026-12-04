import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/providers/pos_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Dialog ubah kuantitas & diskon per-item kasir POS.
class ItemDiscountDialog extends StatefulWidget {
  const ItemDiscountDialog({
    super.key,
    required this.cartItem,
  });

  final CartItem cartItem;

  @override
  State<ItemDiscountDialog> createState() => _ItemDiscountDialogState();
}

class _ItemDiscountDialogState extends State<ItemDiscountDialog> {
  late final TextEditingController _qtyController;
  late final TextEditingController _discountController;
  final _discountFocusNode = FocusNode();
  late DiscountType _discountType;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(text: '${widget.cartItem.quantity}');
    _discountType = widget.cartItem.discountType;
    _discountController = TextEditingController(
      text: widget.cartItem.discountValue > 0
          ? widget.cartItem.discountValue.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _discountController.dispose();
    _discountFocusNode.dispose();
    super.dispose();
  }

  int get _parsedQty => int.tryParse(_qtyController.text.trim()) ?? 0;

  double get _parsedDiscount =>
      double.tryParse(_discountController.text.replaceAll('.', '').trim()) ?? 0;

  double get _previewGross =>
      widget.cartItem.product.price * (_parsedQty > 0 ? _parsedQty : 0);

  String? get _liveDiscountWarning {
    if (_discountType == DiscountType.percent && _parsedDiscount > 100) {
      return 'Persentase diskon tidak boleh melebihi 100%.';
    }
    if (_discountType == DiscountType.nominal &&
        _parsedQty > 0 &&
        _parsedDiscount > _previewGross) {
      return 'Nilai diskon nominal tidak boleh melebihi Subtotal Kotor (${CurrencyFormatter.formatRupiah(_previewGross)}).';
    }
    return null;
  }

  double get _previewDiscountAmount {
    if (_parsedDiscount <= 0 || _previewGross <= 0) return 0;
    if (_discountType == DiscountType.percent) {
      return _previewGross * (_parsedDiscount.clamp(0, 100) / 100);
    }
    return _parsedDiscount.clamp(0, _previewGross);
  }

  double get _previewNet =>
      (_previewGross - _previewDiscountAmount).clamp(0, double.infinity);

  void _save() {
    final posProvider = context.read<PosProvider>();
    final product = widget.cartItem.product;
    final qty = _parsedQty;

    if (qty <= 0) {
      posProvider.removeItem(product.id);
      Navigator.pop(context);
      return;
    }

    final qtyError = posProvider.setItemQuantity(product, qty);
    if (qtyError != null) {
      setState(() {
        _errorText = qtyError;
      });
      return;
    }

    if (_discountType == DiscountType.percent && _parsedDiscount > 100) {
      setState(() {
        _errorText = 'Persentase diskon tidak boleh melebihi 100%.';
      });
      return;
    }

    if (_discountType == DiscountType.nominal &&
        _parsedDiscount > _previewGross) {
      setState(() {
        _errorText =
            'Nilai diskon nominal tidak boleh melebihi Subtotal Kotor (${CurrencyFormatter.formatRupiah(_previewGross)}).';
      });
      return;
    }

    posProvider.setItemDiscount(
      productId: product.id,
      type: _discountType,
      value: _parsedDiscount,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final product = widget.cartItem.product;

    return AlertDialog(
      title: Text(
        product.name,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: c.ink,
        ),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Harga: ${CurrencyFormatter.formatRupiah(product.price)} / ${product.unit}\nStok tersedia: ${product.stock} ${product.unit}',
                style: AppTheme.tabular(
                  TextStyle(fontSize: 13, color: c.mutedInk),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _qtyController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => FocusScope.of(context).requestFocus(
                  _discountFocusNode,
                ),
                decoration: InputDecoration(
                  labelText: 'Kuantitas (${product.unit})',
                  hintText: 'Masukkan jumlah barang',
                  helperText: 'Ketik 0 untuk menghapus item dari keranjang',
                ),
                onChanged: (_) => setState(() => _errorText = null),
              ),
              const SizedBox(height: 16),
              Text(
                'Diskon Per Item (Opsional)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 8),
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
                  selected: {_discountType},
                  onSelectionChanged: (set) {
                    setState(() {
                      _discountType = set.first;
                      _errorText = null;
                    });
                  },
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _discountController,
                focusNode: _discountFocusNode,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: _discountType == DiscountType.percent
                      ? 'Nilai Diskon (%)'
                      : 'Nilai Diskon (Rp)',
                  hintText:
                      _discountType == DiscountType.percent ? '0 - 100' : '0',
                  errorText: _liveDiscountWarning,
                  errorMaxLines: 3,
                  suffixIcon: _discountController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus nilai diskon',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _discountController.clear();
                            setState(() => _errorText = null);
                          },
                        )
                      : null,
                ),
                onChanged: (_) => setState(() => _errorText = null),
              ),
              if (_errorText != null && _errorText != _liveDiscountWarning) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: TextStyle(
                    fontSize: 12,
                    color: c.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.brandTint,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Column(
                  children: [
                    _PreviewRow(
                      'Subtotal Kotor',
                      CurrencyFormatter.formatRupiah(_previewGross),
                    ),
                    _PreviewRow(
                      'Diskon Item',
                      '-${CurrencyFormatter.formatRupiah(_previewDiscountAmount)}',
                    ),
                    Divider(height: 12, color: c.hairline),
                    _PreviewRow(
                      'Total Item',
                      CurrencyFormatter.formatRupiah(_previewNet),
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: c.mutedInk),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow(this.label, this.value, {this.isBold = false});

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                color: isBold ? c.ink : c.mutedInk,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTheme.tabular(
                TextStyle(
                  fontSize: isBold ? 14 : 12,
                  fontWeight: FontWeight.w700,
                  color: isBold ? c.brandText : c.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
