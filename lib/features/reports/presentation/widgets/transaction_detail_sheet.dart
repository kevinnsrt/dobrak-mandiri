import 'package:dobrak_mandiri_app/core/constants/app_constants.dart';
import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/core/utils/date_formatter.dart';
import 'package:dobrak_mandiri_app/core/widgets/overlay_toast.dart';
import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/data/models/transaction.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Bottom sheet detail Nota/Faktur transaksi terstruktur.
class TransactionDetailSheet extends StatelessWidget {
  const TransactionDetailSheet({
    super.key,
    required this.transaction,
  });

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final isCancelled = transaction.isCancelled;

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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.companyName,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.mutedInk,
                        ),
                      ),
                      Text(
                        transaction.invoiceNumber,
                        style: AppTheme.tabular(
                          TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isCancelled ? c.dangerBg : c.brandTint,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Text(
                    transaction.status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isCancelled ? c.danger : c.brandText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Tanggal: ${DateFormatter.formatDateTime(transaction.timestamp)} • Kasir: ${transaction.cashierName}',
              style: AppTheme.tabular(
                TextStyle(fontSize: 12, color: c.mutedInk),
              ),
            ),
            if (transaction.customerName != null &&
                transaction.customerName!.isNotEmpty)
              Text(
                'Pelanggan: ${transaction.customerName}',
                style: TextStyle(fontSize: 12, color: c.mutedInk),
              ),
            const Divider(height: 24),
            Text(
              'Daftar Barang',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            ...transaction.items.map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.productName} (${item.quantity} ${item.unit})',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatRupiah(item.totalPrice),
                          style: AppTheme.tabular(
                            TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.discountAmount > 0)
                      Text(
                        'Diskon item: -${CurrencyFormatter.formatRupiah(item.discountAmount)}',
                        style: AppTheme.tabular(
                          TextStyle(
                            fontSize: 12,
                            color: c.warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 20),
            _DetailRow(
              'Subtotal Kotor',
              CurrencyFormatter.formatRupiah(transaction.grossSubtotal),
            ),
            if (transaction.totalItemDiscount > 0)
              _DetailRow(
                'Diskon Item',
                '-${CurrencyFormatter.formatRupiah(transaction.totalItemDiscount)}',
              ),
            if (transaction.globalDiscountAmount > 0)
              _DetailRow(
                'Diskon Global',
                '-${CurrencyFormatter.formatRupiah(transaction.globalDiscountAmount)}',
              ),
            _DetailRow(
              'PPN (11%)',
              CurrencyFormatter.formatRupiah(transaction.ppn),
            ),
            _DetailRow('Metode Bayar', transaction.paymentMethod.label),
            if (transaction.paymentMethod == PaymentMethod.cash) ...[
              _DetailRow(
                'Uang Dibayar',
                CurrencyFormatter.formatRupiah(transaction.cashPaid),
              ),
              _DetailRow(
                'Kembalian',
                CurrencyFormatter.formatRupiah(transaction.change),
              ),
            ] else if (transaction.transferReference != null &&
                transaction.transferReference!.isNotEmpty)
              _DetailRow('Ref. Transfer', transaction.transferReference!),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.brandTint,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Transaksi',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: c.ink,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatRupiah(transaction.grandTotal),
                    style: AppTheme.tabular(
                      TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: c.brandText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: transaction.toReceiptText()),
                      );
                      if (context.mounted) {
                        showOverlayToast(
                          context,
                          'Nota Faktur disalin ke clipboard.',
                        );
                      }
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Salin Teks Nota'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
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
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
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
