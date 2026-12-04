import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/data/models/transaction.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/digital_receipt_dialog.dart';
import 'package:dobrak_mandiri_app/providers/pos_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Dialog penyelesaian pembayaran POS (Tunai / Transfer Manual tanpa QRIS/Gateway).
class PaymentCheckoutDialog extends StatefulWidget {
  const PaymentCheckoutDialog({super.key});

  @override
  State<PaymentCheckoutDialog> createState() => _PaymentCheckoutDialogState();
}

class _PaymentCheckoutDialogState extends State<PaymentCheckoutDialog> {
  final _cashController = TextEditingController();
  final _transferRefController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _cashFocusNode = FocusNode();
  final _transferRefFocusNode = FocusNode();

  PaymentMethod _selectedMethod = PaymentMethod.cash;
  double _cashPaid = 0;

  @override
  void dispose() {
    _cashController.dispose();
    _transferRefController.dispose();
    _customerNameController.dispose();
    _cashFocusNode.dispose();
    _transferRefFocusNode.dispose();
    super.dispose();
  }

  void _setQuickCash(double amount) {
    setState(() {
      _cashPaid = amount;
      _cashController.text = amount.round().toString();
    });
  }

  Future<void> _confirmCheckout(PosProvider pos) async {
    final result = await pos.checkout(
      paymentMethod: _selectedMethod,
      cashPaid:
          _selectedMethod == PaymentMethod.cash ? _cashPaid : pos.grandTotal,
      transferReference: _selectedMethod == PaymentMethod.manualTransfer
          ? _transferRefController.text
          : null,
      customerName: _customerNameController.text,
    );

    if (!mounted) return;

    if (result.isSuccess && result.transaction != null) {
      Navigator.pop(context);
      await _showReceipt(result.transaction!, result.isOfflineSaved);
    } else {
      final c = context.palette;
      await showDialog<void>(
        context: context,
        builder: (errContext) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.error_outline, color: c.danger),
              const SizedBox(width: 10),
              const Expanded(child: Text('Transaksi Gagal')),
            ],
          ),
          content: SingleChildScrollView(child: Text(result.message)),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(errContext),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _showReceipt(
    Transaction transaction,
    bool isOfflineSaved,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DigitalReceiptDialog(
        transaction: transaction,
        isOfflineSaved: isOfflineSaved,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final pos = context.watch<PosProvider>();
    final grandTotal = pos.grandTotal;
    final roundedGrandTotal = grandTotal.roundToDouble();
    final change =
        _cashPaid >= roundedGrandTotal ? _cashPaid - roundedGrandTotal : 0.0;
    final isCashValid = _selectedMethod != PaymentMethod.cash ||
        _cashPaid.round() >= grandTotal.round();

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.receipt_long, color: c.brandText),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Selesaikan Pembayaran',
              style: TextStyle(fontSize: 18, color: c.ink),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.brandTint,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Column(
                  children: [
                    Text(
                      'Total Tagihan',
                      style: TextStyle(fontSize: 12, color: c.mutedInk),
                    ),
                    Text(
                      CurrencyFormatter.formatRupiah(grandTotal),
                      style: AppTheme.tabular(
                        TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: c.brandText,
                        ),
                      ),
                    ),
                    if (pos.totalItemDiscount > 0 ||
                        pos.globalDiscountAmount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Termasuk total diskon -${CurrencyFormatter.formatRupiah(pos.totalItemDiscount + pos.globalDiscountAmount)}',
                          style: AppTheme.tabular(
                            TextStyle(
                              fontSize: 12,
                              color: c.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _customerNameController,
                enabled: !pos.isSubmitting,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) {
                  FocusScope.of(context).requestFocus(
                    _selectedMethod == PaymentMethod.cash
                        ? _cashFocusNode
                        : _transferRefFocusNode,
                  );
                },
                decoration: const InputDecoration(
                  labelText: 'Nama Pelanggan / Proyek (Opsional)',
                  hintText: 'Nama pelanggan atau proyek',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Metode Pembayaran Manual',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: PaymentMethod.values.map((method) {
                  final isSelected = _selectedMethod == method;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: pos.isSubmitting
                            ? null
                            : () {
                                setState(() {
                                  _selectedMethod = method;
                                });
                              },
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusMd),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? c.brand : c.subtleBg,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                            border: Border.all(
                              color: isSelected ? c.brand : c.borderSubtle,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                method == PaymentMethod.cash
                                    ? Icons.payments_outlined
                                    : Icons.account_balance_outlined,
                                size: 18,
                                color: isSelected ? c.onBrand : c.ink,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  method.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected ? c.onBrand : c.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              if (_selectedMethod == PaymentMethod.cash) ...[
                TextField(
                  controller: _cashController,
                  focusNode: _cashFocusNode,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  enabled: !pos.isSubmitting,
                  onSubmitted: (_) {
                    if (isCashValid && !pos.isSubmitting) {
                      _confirmCheckout(pos);
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: 'Uang Tunai Dibayar (Rp)',
                    prefixIcon: Icon(Icons.money),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _cashPaid = CurrencyFormatter.parseInput(val);
                    });
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('Uang Pas'),
                      onPressed: pos.isSubmitting
                          ? null
                          : () => _setQuickCash(roundedGrandTotal),
                    ),
                    for (final preset in [
                      50000.0,
                      100000.0,
                      200000.0,
                      500000.0,
                    ])
                      ActionChip(
                        label: Text(
                          CurrencyFormatter.formatRupiah(preset),
                          style: AppTheme.tabular(const TextStyle()),
                        ),
                        onPressed: pos.isSubmitting
                            ? null
                            : () => _setQuickCash(preset),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Uang Kembalian:',
                        style: TextStyle(fontSize: 13, color: c.mutedInk),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        CurrencyFormatter.formatRupiah(change),
                        textAlign: TextAlign.end,
                        style: AppTheme.tabular(
                          TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isCashValid ? c.brandText : c.danger,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.subtleBg,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 20,
                        color: c.brandText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Verifikasi manual: pastikan bukti transfer dari pelanggan sudah diterima di rekening toko sebelum konfirmasi transaksi.',
                          style: TextStyle(fontSize: 12, color: c.ink),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _transferRefController,
                  focusNode: _transferRefFocusNode,
                  enabled: !pos.isSubmitting,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (!pos.isSubmitting) _confirmCheckout(pos);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Nama Bank / No. Referensi (Opsional)',
                    hintText: 'Bank dan nomor referensi',
                    prefixIcon: Icon(Icons.confirmation_number_outlined),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: pos.isSubmitting ? null : () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: c.mutedInk),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: (isCashValid && !pos.isSubmitting)
              ? () => _confirmCheckout(pos)
              : null,
          child: pos.isSubmitting
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: c.onBrand,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Konfirmasi Bayar',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
        ),
      ],
    );
  }
}
