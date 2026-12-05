import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/customer.dart';
import '../../../core/models/transaction.dart';
import '../../../core/services/customer_service.dart';
import '../../../core/services/transaction_service.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../models/cart_item.dart';
import 'payment_success_screen.dart';

/// Payment Screen - Layar pembayaran dengan dukungan potongan otomatis Member (Pelanggan Tetap)
/// serta potongan manual (Rp / %) untuk Pelanggan Biasa sebelum checkout
class PaymentScreen extends StatefulWidget {
  final List<CartItem> cartItems;

  const PaymentScreen({super.key, required this.cartItems});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final TransactionService _transactionService = TransactionService();
  final TextEditingController _paymentController = TextEditingController();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _manualDiscountController =
      TextEditingController();
  final Uuid _uuid = const Uuid();
  final CustomerService _customerService = CustomerService();
  final NumberFormat _currency = NumberFormat('#,###', 'id_ID');

  TextEditingController? _autoCompleteFieldController;
  bool _isSettingCustomerProgrammatically = false;

  double _subtotal = 0;
  double _memberDiscount = 0; // Otomatis dari pengaturan Member terpilih
  double _manualDiscount = 0; // Input manual (Pelanggan Biasa / member tanpa diskon khusus)
  String _manualDiscountType = Customer.discountTypeFixed; // 'fixed' (Rp) atau 'percent' (%)
  double _total = 0;
  double _payment = 0;
  double _change = 0;
  bool _isProcessing = false;
  String? _discountError;
  List<Customer> _customers = [];
  Customer? _selectedCustomer;

  double get _totalAdditionalDiscount =>
      (_memberDiscount + _manualDiscount).roundToDouble();

  bool get _hasAutomaticMemberDiscount =>
      _selectedCustomer != null && _selectedCustomer!.hasDiscount;

  bool get _canProcessPayment =>
      widget.cartItems.isNotEmpty &&
      _discountError == null &&
      _totalAdditionalDiscount >= 0 &&
      _totalAdditionalDiscount <= _subtotal &&
      _total >= 0 &&
      _payment >= _total;

  @override
  void initState() {
    super.initState();
    _calculateTotals();
    _loadCustomers();
  }

  @override
  void dispose() {
    _paymentController.dispose();
    _customerNameController.dispose();
    _manualDiscountController.dispose();
    super.dispose();
  }

  void _calculateTotals() {
    _subtotal = 0;
    for (final item in widget.cartItems) {
      _subtotal += item.totalPrice; // totalPrice sudah termasuk diskon produk
    }
    _subtotal = _subtotal.roundToDouble();

    // Hitung otomatis potongan khusus member jika pelanggan tetap terpilih
    if (_selectedCustomer != null && _selectedCustomer!.hasDiscount) {
      _memberDiscount = _selectedCustomer!.calculateDiscount(_subtotal);
      _manualDiscount = 0;
      _discountError = null;
      _total = (_subtotal - _memberDiscount).clamp(0.0, _subtotal).roundToDouble();
      _calculateChange();
      return;
    }

    _memberDiscount = 0;

    // Hitung potongan manual untuk pelanggan biasa / member tanpa potongan khusus
    final rawText = _manualDiscountController.text.trim();
    if (rawText.isEmpty) {
      _manualDiscount = 0;
      _discountError = null;
      _total = _subtotal;
      _calculateChange();
      return;
    }

    if (_manualDiscountType == Customer.discountTypePercent) {
      final pct = double.tryParse(rawText.replaceAll(',', '.'));
      if (pct == null || pct < 0) {
        _manualDiscount = 0;
        _discountError = 'Persentase potongan tidak valid';
        _total = _subtotal;
      } else if (pct > 100) {
        _manualDiscount = 0;
        _discountError = 'Persentase potongan maksimal 100%';
        _total = 0;
      } else {
        _discountError = null;
        _manualDiscount = ((_subtotal * pct) / 100.0).roundToDouble();
        _total = (_subtotal - _manualDiscount).clamp(0.0, _subtotal).roundToDouble();
      }
    } else {
      final nominal = ThousandsSeparatorInputFormatter.parseToDouble(rawText);
      if (nominal == null || nominal < 0) {
        _manualDiscount = 0;
        _discountError = 'Potongan harga tidak boleh negatif';
        _total = _subtotal;
      } else if (nominal > _subtotal) {
        _manualDiscount = nominal.roundToDouble();
        _discountError =
            'Potongan harga tidak boleh melebihi subtotal (Rp ${_currency.format(_subtotal)})';
        _total = 0;
      } else {
        _discountError = null;
        _manualDiscount = nominal.roundToDouble();
        _total = (_subtotal - _manualDiscount).roundToDouble();
      }
    }
    _calculateChange();
  }

  void _calculateChange() {
    _change = (_payment - _total).roundToDouble();
  }

  void _selectMember(Customer customer) {
    _isSettingCustomerProgrammatically = true;
    setState(() {
      _selectedCustomer = customer;
      _customerNameController.text = customer.name;
      _autoCompleteFieldController?.text = customer.name;
      if (customer.hasDiscount) {
        // Member sudah memiliki potongan otomatis, bersihkan input manual agar tidak ganda
        _manualDiscountController.clear();
        _manualDiscount = 0;
      }
      _calculateTotals();
    });
    _isSettingCustomerProgrammatically = false;
  }

  void _clearSelectedCustomer() {
    _isSettingCustomerProgrammatically = true;
    setState(() {
      _selectedCustomer = null;
      _customerNameController.clear();
      _autoCompleteFieldController?.clear();
      _calculateTotals();
    });
    _isSettingCustomerProgrammatically = false;
  }

  void _onPaymentChanged(String value) {
    setState(() {
      _payment = (ThousandsSeparatorInputFormatter.parseToDouble(value) ?? 0)
          .roundToDouble();
      _calculateChange();
    });
  }

  void _onManualDiscountChanged(String _) {
    setState(() {
      _calculateTotals();
    });
  }

  void _setManualDiscountType(String type) {
    if (_manualDiscountType == type) return;
    setState(() {
      _manualDiscountType = type;
      _manualDiscountController.clear();
      _manualDiscount = 0;
      _discountError = null;
      _calculateTotals();
    });
  }

  void _setExactAmount() {
    if (_discountError != null) return;
    setState(() {
      _payment = _total;
      final formatted = _total > 0
          ? ThousandsSeparatorInputFormatter.formatNumber(_total)
          : '0';
      _paymentController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
      _calculateChange();
    });
  }

  String _safeInitial(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.substring(0, 1).toUpperCase();
  }

  Future<void> _loadCustomers() async {
    try {
      final list = await _customerService.getAllCustomers();
      if (!mounted) return;
      setState(() {
        _customers = list;
      });
    } catch (_) {}
  }

  Future<void> _processPayment() async {
    if (widget.cartItems.isEmpty) {
      SnackBarUtils.showWarning(context, 'Keranjang belanja kosong');
      return;
    }

    if (_discountError != null ||
        _totalAdditionalDiscount > _subtotal ||
        _totalAdditionalDiscount < 0) {
      SnackBarUtils.showWarning(
        context,
        'Potongan harga tidak boleh melebihi subtotal belanja',
      );
      return;
    }

    if (_payment < _total) {
      SnackBarUtils.showWarning(context, 'Jumlah pembayaran kurang');
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final transactionItems = widget.cartItems.map((cartItem) {
        return TransactionItem(
          id: _uuid.v4(),
          transactionId: '',
          productId: cartItem.product.id,
          productName: cartItem.product.name,
          quantity: cartItem.quantity,
          price: cartItem.product.price,
          discount: cartItem.product.discount,
        );
      }).toList();

      final customerName = _customerNameController.text.trim();
      final transaction = await _transactionService.createTransaction(
        items: transactionItems,
        paymentAmount: _payment,
        additionalDiscount: _totalAdditionalDiscount,
        customerId: _selectedCustomer?.id,
        customerName:
            customerName.isEmpty ? (_selectedCustomer?.name) : customerName,
      );

      if (!mounted) return;

      FocusScope.of(context).unfocus();
      final navigator = Navigator.of(context);
      navigator.pop(true);
      navigator.push(
        MaterialPageRoute(
          builder: (_) => PaymentSuccessScreen(transaction: transaction),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(
        context,
        e
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('Invalid argument(s): ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isManualPercent =
        _manualDiscountType == Customer.discountTypePercent;

    return Scaffold(
      body: SafeArea(
        child: _isProcessing
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header dengan tombol kembali
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () {
                                FocusScope.of(context).unfocus();
                                Navigator.pop(context);
                              },
                              tooltip: 'Kembali',
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Pembayaran',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Ringkasan Pesanan
                        Text(
                          'Ringkasan Pesanan',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),

                        const SizedBox(height: 12),

                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                ...widget.cartItems.map((item) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.product.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                'Rp ${_currency.format(item.product.finalPrice)} x ${item.quantity}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Rp ${_currency.format(item.totalPrice)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                const Divider(),
                                _buildSummaryRow('Subtotal', _subtotal),
                                if (_memberDiscount > 0)
                                  _buildSummaryRow(
                                    'Potongan Member (${_selectedCustomer!.discountLabel})',
                                    -_memberDiscount,
                                    color: const Color(0xFF2E7D32),
                                  ),
                                if (_manualDiscount > 0)
                                  _buildSummaryRow(
                                    'Potongan Harga',
                                    -_manualDiscount,
                                    color: _discountError != null
                                        ? colorScheme.error
                                        : const Color(0xFFD97706),
                                  ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Total',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        'Rp ${_currency.format(_total)}',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: colorScheme.primary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Bagian Pelanggan (Member / Pelanggan Biasa)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Pelanggan',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedCustomer != null
                                    ? const Color(0xFF2E7D32)
                                    : const Color(0xFF424242),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Member',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFFFFFFF),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Autocomplete<Customer>(
                          displayStringForOption: (c) => c.name,
                          optionsBuilder: (TextEditingValue textEditingValue) {
                            final q =
                                textEditingValue.text.trim().toLowerCase();
                            if (q.isEmpty) {
                              return const Iterable<Customer>.empty();
                            }
                            return _customers
                                .where(
                                  (c) =>
                                      c.name.toLowerCase().contains(q) ||
                                      (c.phone ?? '').toLowerCase().contains(q),
                                )
                                .take(10);
                          },
                          onSelected: _selectMember,
                          fieldViewBuilder: (context, controller, focusNode,
                              onFieldSubmitted) {
                            _autoCompleteFieldController = controller;
                            return TextField(
                              controller: controller,
                              focusNode: focusNode,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                hintText:
                                    'Pilih member atau ketik nama pelanggan biasa',
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_selectedCustomer != null ||
                                        controller.text.isNotEmpty)
                                      IconButton(
                                        tooltip: 'Hapus pelanggan',
                                        icon: const Icon(Icons.close),
                                        onPressed: _clearSelectedCustomer,
                                      ),
                                    IconButton(
                                      tooltip: 'Pilih dari daftar',
                                      icon: const Icon(
                                        Icons.arrow_drop_down_circle_outlined,
                                      ),
                                      onPressed: _showCustomerPicker,
                                    ),
                                  ],
                                ),
                                helperText: _selectedCustomer != null
                                    ? 'Pelanggan tetap terpilih'
                                    : 'Pilih member untuk potongan otomatis, atau ketik manual untuk pelanggan biasa',
                                helperMaxLines: 2,
                              ),
                              onChanged: (value) {
                                if (_isSettingCustomerProgrammatically) return;
                                final switchedToNonMember =
                                    _selectedCustomer != null &&
                                        value.trim().toLowerCase() !=
                                            _selectedCustomer!.name
                                                .toLowerCase();
                                _customerNameController.text = value;
                                if (switchedToNonMember) {
                                  setState(() {
                                    _selectedCustomer = null;
                                    _calculateTotals();
                                  });
                                } else {
                                  setState(() {});
                                }
                              },
                              onSubmitted: (_) => onFieldSubmitted(),
                            );
                          },
                          optionsViewBuilder: (context, onSelected, options) {
                            return Align(
                              alignment: Alignment.topLeft,
                              child: Material(
                                elevation: 4,
                                borderRadius: BorderRadius.circular(8),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 220,
                                    minWidth: 280,
                                    maxWidth: 640,
                                  ),
                                  child: ListView.builder(
                                    padding: EdgeInsets.zero,
                                    shrinkWrap: true,
                                    itemCount: options.length,
                                    itemBuilder: (context, index) {
                                      final c = options.elementAt(index);
                                      return ListTile(
                                        dense: true,
                                        leading: CircleAvatar(
                                          radius: 14,
                                          child: Text(_safeInitial(c.name)),
                                        ),
                                        title: Text(
                                          c.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        subtitle: c.phone != null
                                            ? Text(
                                                c.phone!,
                                                overflow: TextOverflow.ellipsis,
                                              )
                                            : null,
                                        trailing: c.hasDiscount
                                            ? Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFF2E7D32),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  c.discountLabel,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFFFFFFFF),
                                                  ),
                                                ),
                                              )
                                            : null,
                                        onTap: () => onSelected(c),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // Bagian Potongan Harga: Otomatis untuk Member, Manual untuk Pelanggan Biasa
                        Text(
                          'Potongan Harga',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),

                        const SizedBox(height: 12),

                        if (_hasAutomaticMemberDiscount)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Potongan Khusus Member (${_selectedCustomer!.discountLabel})',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '-Rp ${_currency.format(_memberDiscount)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Color(0xFF2E7D32),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Diterapkan otomatis untuk ${_selectedCustomer!.name}. Untuk mengubah potongan member, edit melalui menu Member.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          if (_selectedCustomer != null &&
                              !_selectedCustomer!.hasDiscount)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(
                                '${_selectedCustomer!.name} belum memiliki potongan khusus di menu Member. Anda dapat mengisi potongan manual di bawah ini.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Nominal (Rp)'),
                                selected: !isManualPercent,
                                showCheckmark: false,
                                onSelected: (_) => _setManualDiscountType(
                                  Customer.discountTypeFixed,
                                ),
                              ),
                              ChoiceChip(
                                label: const Text('Persen (%)'),
                                selected: isManualPercent,
                                showCheckmark: false,
                                onSelected: (_) => _setManualDiscountType(
                                  Customer.discountTypePercent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _manualDiscountController,
                            keyboardType: isManualPercent
                                ? const TextInputType.numberWithOptions(
                                    decimal: true,
                                  )
                                : TextInputType.number,
                            inputFormatters: isManualPercent
                                ? [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d{0,3}([.,]\d{0,2})?$'),
                                    ),
                                  ]
                                : [ThousandsSeparatorInputFormatter()],
                            decoration: InputDecoration(
                              prefixText: isManualPercent ? null : 'Rp ',
                              suffixText: isManualPercent ? '%' : null,
                              hintText: isManualPercent ? '0' : 'Contoh: 1.500',
                              helperText: isManualPercent
                                  ? 'Input potongan persen manual (0 - 100%)'
                                  : 'Maksimal Rp ${_currency.format(_subtotal)}',
                              errorText: _discountError,
                              errorMaxLines: 2,
                            ),
                            onChanged: _onManualDiscountChanged,
                          ),
                        ],

                        const SizedBox(height: 24),

                        // Jumlah Pembayaran
                        Text(
                          'Jumlah Pembayaran',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),

                        const SizedBox(height: 12),

                        TextField(
                          controller: _paymentController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            ThousandsSeparatorInputFormatter(),
                          ],
                          decoration: InputDecoration(
                            prefixText: 'Rp ',
                            hintText: '0',
                            suffixIcon: TextButton(
                              onPressed: _discountError == null
                                  ? _setExactAmount
                                  : null,
                              child: const Text('Pas'),
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          onChanged: _onPaymentChanged,
                        ),

                        const SizedBox(height: 20),

                        // Tombol Nominal Cepat
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            10000,
                            20000,
                            50000,
                            100000,
                            150000,
                            200000,
                          ].map((amount) {
                            return OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _payment = amount.toDouble();
                                  final formatted =
                                      ThousandsSeparatorInputFormatter
                                          .formatNumber(amount);
                                  _paymentController.value = TextEditingValue(
                                    text: formatted,
                                    selection: TextSelection.collapsed(
                                      offset: formatted.length,
                                    ),
                                  );
                                  _calculateChange();
                                });
                              },
                              child: Text('Rp ${_currency.format(amount)}'),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 24),

                        // Kartu Kembalian / Kurang (solid tegas tanpa pastel)
                        if (_payment > 0 && _discountError == null)
                          Card(
                            color: _change >= 0
                                ? const Color(0xFF2E7D32)
                                : const Color(0xFFC62828),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _change >= 0 ? 'Kembalian' : 'Kurang',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFFFFFFF),
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      'Rp ${_currency.format(_change.abs())}',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFFFFFFF),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        const SizedBox(height: 24),

                        // Tombol Proses Pembayaran
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed:
                                _canProcessPayment ? _processPayment : null,
                            child: const Text(
                              'Proses Pembayaran',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _showCustomerPicker() async {
    final selected = await showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _CustomerPickerSheet(
        customers: _customers,
        safeInitial: _safeInitial,
      ),
    );

    if (selected != null && mounted) {
      _selectMember(selected);
    }
  }

  Widget _buildSummaryRow(String label, double amount, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${amount < 0 ? '-' : ''}Rp ${_currency.format(amount.abs())}',
            style: TextStyle(fontWeight: FontWeight.w500, color: color),
          ),
        ],
      ),
    );
  }
}

/// BottomSheet pemilih pelanggan berbasis StatefulWidget agar controller aman dari dispose dini
class _CustomerPickerSheet extends StatefulWidget {
  final List<Customer> customers;
  final String Function(String name) safeInitial;

  const _CustomerPickerSheet({
    required this.customers,
    required this.safeInitial,
  });

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  final _searchController = TextEditingController();
  late List<Customer> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = List.of(widget.customers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilter(String q) {
    setState(() {
      if (q.trim().isEmpty) {
        _filtered = List.of(widget.customers);
      } else {
        final lower = q.toLowerCase();
        _filtered = widget.customers.where((c) {
          return c.name.toLowerCase().contains(lower) ||
              (c.phone ?? '').toLowerCase().contains(lower);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Cari nama atau nomor telepon...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: _applyFilter,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _filtered.isEmpty
                    ? Center(
                        child: Text(
                          'Tidak ada data pelanggan',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _filtered.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final c = _filtered[index];
                          return ListTile(
                            leading: CircleAvatar(
                              child: Text(widget.safeInitial(c.name)),
                            ),
                            title: Text(c.name),
                            subtitle: c.phone != null ? Text(c.phone!) : null,
                            trailing: c.hasDiscount
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2E7D32),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Diskon ${c.discountLabel}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFFFFFFF),
                                      ),
                                    ),
                                  )
                                : null,
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              Navigator.pop(context, c);
                            },
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
