import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../core/models/transaction.dart' as model;
import '../../../core/services/transaction_service.dart';
import '../../../core/services/receipt_printer_service.dart';
import '../../../core/utils/snackbar_utils.dart';

/// Transaction Detail Dialog - Menampilkan detail transaksi
class TransactionDetailDialog extends StatefulWidget {
  final model.Transaction transaction;

  const TransactionDetailDialog({
    super.key,
    required this.transaction,
  });

  @override
  State<TransactionDetailDialog> createState() => _TransactionDetailDialogState();
}

class _TransactionDetailDialogState extends State<TransactionDetailDialog> {
  final TransactionService _transactionService = TransactionService();
  final ReceiptPrinterService _printerService = ReceiptPrinterService();
  List<model.TransactionItem> _items = [];
  bool _isLoading = true;
  bool _isPrinting = false;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final items = await _transactionService.getTransactionItems(widget.transaction.transactionId);
      if (mounted) {
        setState(() {
          _items = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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

      // Create transaction with items for printing
      final transactionWithItems = widget.transaction.copyWith(items: _items);

      // Print receipt
      await _printerService.printReceipt(transactionWithItems);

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
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header tanpa ikon dan tanpa tombol X
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Detail Transaksi',
                    style: TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.transaction.transactionId,
                    style: const TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Transaction Info (tanpa ikon)
                    _buildInfoRow(
                      'Tanggal',
                      DateFormat('dd MMM yyyy, HH:mm')
                          .format(widget.transaction.timestamp),
                    ),
                    if (widget.transaction.customerName != null) ...[
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        'Pelanggan',
                        widget.transaction.customerName!,
                      ),
                    ],

                    const Divider(height: 32),

                    // Items
                    const Text(
                      'Item Pembelian',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    if (_isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_items.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Tidak ada item',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ),
                      )
                    else
                      ..._items.map((item) {
                      // Calculate item total (already includes item discount)
                      final itemTotal = item.lineTotal;
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'qty × ${item.quantity}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Rp ${NumberFormat('#,###', 'id_ID').format(itemTotal)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                    const Divider(height: 32),

                    // Summary - Calculate subtotal from items (after item discounts)
                    Builder(
                      builder: (context) {
                        final calculatedSubtotal = _items.fold<double>(
                          0,
                          (sum, item) => sum + item.lineTotal,
                        );
                        return Column(
                          children: [
                            _buildSummaryRow('Subtotal', calculatedSubtotal, isBold: false),
                            const SizedBox(height: 8),
                            
                            if (widget.transaction.discount > 0) ...[
                              _buildSummaryRow(
                                'Potongan Harga',
                                -widget.transaction.discount,
                                isBold: false,
                                color: Colors.red,
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        );
                      },
                    ),
                    
                    const Divider(height: 16),
                    _buildSummaryRow('Total', widget.transaction.total, isBold: true, isLarge: true),
                    const SizedBox(height: 16),
                    
                    _buildSummaryRow('Dibayar', widget.transaction.paymentAmount, isBold: false),
                    const SizedBox(height: 8),
                    _buildSummaryRow(
                      'Kembalian',
                      widget.transaction.changeAmount,
                      isBold: false,
                      color: Colors.green,
                    ),
                  ],
                ),
              ),
            ),

            // Footer Actions (tanpa ikon pada Cetak Struk dan Tutup)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _isPrinting ? null : _printReceipt,
                      child: Text(
                        _isPrinting ? 'Mencetak...' : 'Cetak Struk',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFC62828),
                        foregroundColor: const Color(0xFFFFFFFF),
                      ),
                      child: const Text('Tutup'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(
    String label,
    double value, {
    bool isBold = false,
    bool isLarge = false,
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isLarge ? 18 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Rp ${NumberFormat('#,###', 'id_ID').format(value.abs())}',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isLarge ? 20 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
