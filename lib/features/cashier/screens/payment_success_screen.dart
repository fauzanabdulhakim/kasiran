import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../core/models/transaction.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../core/services/receipt_printer_service.dart';

/// Payment Success Screen - Layar sukses pembayaran
class PaymentSuccessScreen extends StatefulWidget {
  final Transaction transaction;

  const PaymentSuccessScreen({
    super.key,
    required this.transaction,
  });

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen> {
  static final NumberFormat _currencyFormat = NumberFormat('#,###', 'id_ID');
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _timeFormat = DateFormat('HH:mm');

  final ReceiptPrinterService _printerService = ReceiptPrinterService();
  bool _isPrinting = false;

  String _formatRupiah(double value) => 'Rp ${_currencyFormat.format(value.round())}';

  String _formatPercent(double value) {
    return value == value.roundToDouble()
        ? '${value.round()}%'
        : '${value.toStringAsFixed(1)}%';
  }

  Future<void> _printReceipt() async {
    if (_isPrinting) return;

    setState(() {
      _isPrinting = true;
    });

    try {
      // Check if printer connected
      final isConnected = await _printerService.isPrinterConnected();

      if (!isConnected) {
        if (!mounted) return;
        SnackBarUtils.showError(
          context,
          'Printer tidak terhubung. Hubungkan printer di menu Pengaturan.',
        );
        setState(() {
          _isPrinting = false;
        });
        return;
      }

      if (!mounted) return;
      SnackBarUtils.showLoading(context, 'Mencetak struk...');

      // Print receipt
      await _printerService.printReceipt(widget.transaction);

      // Wait for print to complete
      await Future.delayed(const Duration(milliseconds: 1500));

      if (!mounted) return;

      // Clear loading snackbar
      ScaffoldMessenger.of(context).clearSnackBars();

      // Small delay
      await Future.delayed(const Duration(milliseconds: 200));

      if (!mounted) return;
      SnackBarUtils.showSuccess(context, 'Struk berhasil dicetak!');
    } catch (e) {
      if (!mounted) return;

      // Clear loading snackbar
      ScaffoldMessenger.of(context).clearSnackBars();

      // Small delay
      await Future.delayed(const Duration(milliseconds: 200));

      if (!mounted) return;
      SnackBarUtils.showError(context, 'Gagal mencetak: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isPrinting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final tx = widget.transaction;
    final items = tx.items;

    final totalQty = items.fold<int>(0, (sum, item) => sum + item.quantity);
    final originalItemsSubtotal = items.fold<double>(
      0,
      (sum, item) => sum + (item.price * item.quantity).roundToDouble(),
    );
    final itemsSubtotalAfterDiscount = items.fold<double>(
      0,
      (sum, item) => sum + item.lineTotal,
    );
    final displaySubtotal =
        items.isNotEmpty ? originalItemsSubtotal : tx.subtotal;
    final itemDiscountTotal = items.isNotEmpty
        ? (originalItemsSubtotal - itemsSubtotalAfterDiscount)
            .clamp(0.0, double.infinity)
        : 0.0;
    final isMember = tx.customerId != null && tx.customerId!.isNotEmpty;
    final displayCustomerName =
        (tx.customerName != null && tx.customerName!.trim().isNotEmpty)
            ? tx.customerName!.trim()
            : 'Umum';

    final discountColor =
        isDark ? const Color(0xFFEF9A9A) : const Color(0xFFC62828);
    final changeColor =
        isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              child: Column(
                children: [
                  // Ikon sukses hijau solid tegas dengan centang putih
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2E7D32),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 56,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Pembayaran Berhasil!',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 6),

                  Text(
                    'ID Transaksi: ${tx.transactionId}',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  // Kartu Detail Transaksi Lengkap
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Informasi Tanggal, Waktu, & Pelanggan
                          _buildDetailRow(
                            context,
                            'Tanggal',
                            _dateFormat.format(tx.timestamp),
                          ),
                          const SizedBox(height: 10),
                          _buildDetailRow(
                            context,
                            'Waktu',
                            _timeFormat.format(tx.timestamp),
                          ),
                          const SizedBox(height: 10),
                          _buildDetailRow(
                            context,
                            'Pelanggan',
                            displayCustomerName,
                          ),

                          // Daftar Produk Pembelian
                          if (items.isNotEmpty) ...[
                            const Divider(height: 28),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Daftar Produk',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '$totalQty item',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...items.asMap().entries.map((entry) {
                              final isLast = entry.key == items.length - 1;
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: isLast ? 0 : 12,
                                ),
                                child: _buildProductItemRow(
                                  context,
                                  item: entry.value,
                                  discountColor: discountColor,
                                ),
                              );
                            }),
                          ],

                          const Divider(height: 28),

                          // Ringkasan Subtotal & Diskon / Potongan
                          _buildDetailRow(
                            context,
                            'Subtotal',
                            _formatRupiah(displaySubtotal),
                          ),

                          if (itemDiscountTotal > 0) ...[
                            const SizedBox(height: 10),
                            _buildDetailRow(
                              context,
                              'Diskon Produk',
                              '- ${_formatRupiah(itemDiscountTotal)}',
                              valueColor: discountColor,
                            ),
                          ],

                          if (tx.discount > 0) ...[
                            const SizedBox(height: 10),
                            _buildDetailRow(
                              context,
                              isMember ? 'Potongan Member' : 'Potongan Harga',
                              '- ${_formatRupiah(tx.discount)}',
                              valueColor: discountColor,
                            ),
                          ],

                          const Divider(height: 24),

                          // Total, Bayar, dan Kembalian
                          _buildDetailRow(
                            context,
                            'Total Pembayaran',
                            _formatRupiah(tx.total),
                            isTotal: true,
                          ),
                          const SizedBox(height: 14),
                          _buildDetailRow(
                            context,
                            'Jumlah Bayar',
                            _formatRupiah(tx.paymentAmount),
                          ),
                          const SizedBox(height: 10),
                          _buildDetailRow(
                            context,
                            'Kembalian',
                            _formatRupiah(tx.changeAmount),
                            valueColor: changeColor,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Tombol Aksi (tanpa ikon pada Cetak Struk dan Selesai)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isPrinting ? null : _printReceipt,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.all(16),
                          ),
                          child: Text(
                            _isPrinting ? 'Mencetak...' : 'Cetak Struk',
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            // Kembali ke Cashier Screen (keranjang sudah dikosongkan)
                            Navigator.of(context).pop();
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.all(16),
                          ),
                          child: const Text('Selesai'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductItemRow(
    BuildContext context, {
    required TransactionItem item,
    required Color discountColor,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasDiscount = item.discount > 0;
    final discountedUnitPrice =
        (item.price - (item.price * item.discount / 100)).roundToDouble();
    final originalLineTotal = (item.price * item.quantity).roundToDouble();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.productName,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${item.quantity} × ${_formatRupiah(hasDiscount ? discountedUnitPrice : item.price)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (hasDiscount) ...[
                    Text(
                      _formatRupiah(item.price),
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    Text(
                      'Diskon ${_formatPercent(item.discount)}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: discountColor,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _formatRupiah(item.lineTotal),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (hasDiscount)
              Text(
                _formatRupiah(originalLineTotal),
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value, {
    bool isTotal = false,
    Color? valueColor,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal ? null : colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 18 : 14,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
