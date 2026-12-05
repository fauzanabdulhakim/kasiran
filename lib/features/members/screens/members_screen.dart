import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/models/customer.dart';
import '../../../core/providers/customer_provider.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/responsive_helper.dart';
import '../../../core/utils/snackbar_utils.dart';
import 'member_detail_screen.dart';

/// Members Screen - Manajemen pelanggan/member dengan ChoiceChip responsif & SliverList
class MembersScreen extends StatefulWidget {
  final bool showBackButton;

  const MembersScreen({super.key, this.showBackButton = false});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _currency = NumberFormat('#,###', 'id_ID');
  String _selectedPeriodKey = '1m';
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadData();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        _loadData(silent: true);
      }
    });
  }

  DateTimeRange _periodRange() {
    final now = DateTime.now();
    final days = switch (_selectedPeriodKey) {
      '3m' => 90,
      '6m' => 180,
      '1y' => 365,
      _ => 30,
    };
    return DateTimeRange(
      start: now.subtract(Duration(days: days)),
      end: now,
    );
  }

  Future<void> _loadData({bool silent = false}) async {
    final range = _periodRange();
    await context.read<CustomerProvider>().loadCustomers(
          searchQuery: _searchController.text.trim(),
          startDate: range.start,
          endDate: range.end,
          silent: silent,
        );
  }

  String _safeInitial(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
  }

  Future<void> _showAddEditDialog({Customer? customer}) async {
    final saved = await showDialog<Customer>(
      context: context,
      builder: (_) => AddEditMemberDialog(
        customer: customer,
        provider: context.read<CustomerProvider>(),
      ),
    );

    if (saved != null && mounted) {
      await _loadData(silent: true);
      if (mounted) {
        SnackBarUtils.showSuccess(
          context,
          customer == null
              ? 'Member berhasil ditambahkan'
              : 'Member berhasil diperbarui',
        );
      }
    }
  }

  Future<void> _deleteCustomer(Customer customer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Member'),
        content: Text('Apakah Anda yakin ingin menghapus ${customer.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await context.read<CustomerProvider>().deleteCustomer(customer.id);
        await _loadData(silent: true);
        if (mounted) {
          SnackBarUtils.showSuccess(context, 'Member berhasil dihapus');
        }
      } catch (e) {
        if (mounted) {
          SnackBarUtils.showError(context, 'Gagal menghapus member: $e');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // Hanya tampilkan tombol kembali jika layar ini memang di-push dengan showBackButton
    // (mencegah tombol kembali palsu pada tab HomeScreen yang dapat mem-pop root route / force close)
    final showBack = widget.showBackButton;

    return Scaffold(
      body: SafeArea(
        child: Consumer<CustomerProvider>(
          builder: (context, provider, _) {
            final totalTx = provider.periodStats.values.fold<int>(
              0,
              (sum, s) => sum + ((s['tx_count'] as num?)?.toInt() ?? 0),
            );

            return LayoutBuilder(
              builder: (context, constraints) {
                final hPad =
                    ResponsiveHelper.horizontalPadding(constraints.maxWidth);

                return RefreshIndicator(
                  onRefresh: () => _loadData(),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (showBack) ...[
                                    IconButton(
                                      icon: const Icon(Icons.arrow_back),
                                      onPressed: () {
                                        if (Navigator.of(context).canPop()) {
                                          Navigator.pop(context);
                                        }
                                      },
                                      tooltip: 'Kembali',
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(
                                    child: Text(
                                      'Member',
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Cari nama atau nomor telepon...',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {});
                                            _loadData(silent: true);
                                          },
                                        )
                                      : null,
                                ),
                                onChanged: _onSearchChanged,
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${provider.customers.length}',
                                              style: const TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Total Member',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '$totalTx',
                                              style: const TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Total Transaksi',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              // Baris tab periode 1 baris utuh (tanpa centang aktif, jarak antar tab rapi & bebas overflow)
                              Row(
                                children: [
                                  for (int i = 0; i < 4; i++) ...[
                                    if (i > 0) const SizedBox(width: 6),
                                    Expanded(
                                      child: Builder(
                                        builder: (context) {
                                          const items = [
                                            ('1m', '1 Bulan'),
                                            ('3m', '3 Bulan'),
                                            ('6m', '6 Bulan'),
                                            ('1y', '1 Tahun'),
                                          ];
                                          final item = items[i];
                                          final isSelected =
                                              _selectedPeriodKey == item.$1;
                                          return Material(
                                            color: isSelected
                                                ? colorScheme.primary
                                                : colorScheme.surface,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              onTap: () {
                                                if (isSelected) return;
                                                setState(
                                                  () => _selectedPeriodKey =
                                                      item.$1,
                                                );
                                                _loadData();
                                              },
                                              child: Container(
                                                height: 38,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: isSelected
                                                        ? colorScheme.primary
                                                        : colorScheme.outline,
                                                  ),
                                                ),
                                                alignment: Alignment.center,
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    item.$2,
                                                    maxLines: 1,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: isSelected
                                                          ? FontWeight.w600
                                                          : FontWeight.w500,
                                                      color: isSelected
                                                          ? const Color(
                                                              0xFFFFFFFF)
                                                          : colorScheme
                                                              .onSurface,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (provider.isLoading && provider.customers.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (provider.customers.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.people_outline,
                                    size: 58,
                                    color: colorScheme.onSurfaceVariant
                                        .withValues(alpha: 0.45),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _searchController.text.isEmpty
                                        ? 'Belum ada member terdaftar'
                                        : 'Member tidak ditemukan',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 88),
                          sliver: SliverList.builder(
                            itemCount: provider.customers.length,
                            itemBuilder: (context, index) {
                              final customer = provider.customers[index];
                              final stat = provider.periodStats[customer.id];
                              final txCount =
                                  (stat?['tx_count'] as num?)?.toInt() ?? 0;
                              final spent =
                                  (stat?['total_spent'] as num?)?.toDouble() ??
                                      0.0;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => MemberDetailScreen(
                                          customer: customer,
                                        ),
                                      ),
                                    );
                                  },
                                  leading: CircleAvatar(
                                    child: Text(
                                      _safeInitial(customer.name),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    customer.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (customer.phone != null)
                                        Text(customer.phone!),
                                      Text(
                                        '${txCount}x transaksi • Rp ${_currency.format(spent)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      if (customer.hasDiscount) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF2E7D32),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Diskon ${customer.discountLabel}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFFFFFFFF),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _showAddEditDialog(customer: customer);
                                      } else if (value == 'delete') {
                                        _deleteCustomer(customer);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Hapus'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Member'),
      ),
    );
  }
}

/// Dialog tambah/edit member beserta pengaturan potongan khusus member
/// Berbasis StatefulWidget agar controller aman dari dispose dini
class AddEditMemberDialog extends StatefulWidget {
  final Customer? customer;
  final CustomerProvider provider;

  const AddEditMemberDialog({
    super.key,
    required this.customer,
    required this.provider,
  });

  @override
  State<AddEditMemberDialog> createState() => _AddEditMemberDialogState();
}

class _AddEditMemberDialogState extends State<AddEditMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _discountController;
  late String _discountType;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.customer;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _phoneController = TextEditingController(text: existing?.phone ?? '');
    _discountType = existing?.discountType ?? Customer.discountTypePercent;
    final initialDiscount = existing?.discountValue ?? 0;
    String initialDiscountText = '';
    if (initialDiscount > 0) {
      if (_discountType == Customer.discountTypeFixed) {
        // Format ribuan bertitik saat tipe potongan adalah nominal Rupiah
        initialDiscountText =
            ThousandsSeparatorInputFormatter.formatNumber(initialDiscount);
      } else {
        initialDiscountText = initialDiscount == initialDiscount.roundToDouble()
            ? initialDiscount.toStringAsFixed(0)
            : initialDiscount.toStringAsFixed(1);
      }
    }
    _discountController = TextEditingController(text: initialDiscountText);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  double _parseDiscountValue() {
    final raw = _discountController.text.trim();
    if (raw.isEmpty) return 0;
    if (_discountType == Customer.discountTypeFixed) {
      return ThousandsSeparatorInputFormatter.parseToDouble(raw) ?? -1;
    }
    return double.tryParse(raw.replaceAll(',', '.')) ?? -1;
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    try {
      final name = _nameController.text.trim();
      final phone = _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim();
      final parsedDiscount = _parseDiscountValue();
      final discountValue = parsedDiscount < 0 ? 0.0 : parsedDiscount;

      Customer resultCustomer;
      if (widget.customer == null) {
        await widget.provider.createCustomer(
          name: name,
          phone: phone,
          discountType: _discountType,
          discountValue: discountValue,
        );
        resultCustomer = Customer(
          id: '',
          name: name,
          phone: phone,
          discountType: _discountType,
          discountValue: discountValue,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      } else {
        resultCustomer = widget.customer!.copyWith(
          name: name,
          phone: phone,
          clearPhone: phone == null,
          discountType: _discountType,
          discountValue: discountValue,
        );
        await widget.provider.updateCustomer(resultCustomer);
      }
      if (mounted) {
        Navigator.pop(context, resultCustomer);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        SnackBarUtils.showError(context, 'Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPercent = _discountType == Customer.discountTypePercent;
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      constraints: const BoxConstraints(maxWidth: 440),
      title: Text(widget.customer == null ? 'Tambah Member' : 'Edit Member'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nama'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Nomor Telepon',
                  hintText: '08xxxxxxxxxx',
                ),
                validator: (value) {
                  if (value != null && value.isNotEmpty && value.length < 10) {
                    return 'Nomor telepon minimal 10 digit';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Potongan Khusus Member',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Persen (%)'),
                    selected: isPercent,
                    showCheckmark: false,
                    onSelected: (_) {
                      if (isPercent) return;
                      setState(() {
                        _discountType = Customer.discountTypePercent;
                        _discountController.clear();
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Nominal (Rp)'),
                    selected: !isPercent,
                    showCheckmark: false,
                    onSelected: (_) {
                      if (!isPercent) return;
                      setState(() {
                        _discountType = Customer.discountTypeFixed;
                        _discountController.clear();
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _discountController,
                keyboardType: isPercent
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : TextInputType.number,
                inputFormatters: isPercent
                    ? [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d{0,3}([.,]\d{0,2})?$'),
                        ),
                      ]
                    : [ThousandsSeparatorInputFormatter()],
                decoration: InputDecoration(
                  labelText: isPercent
                      ? 'Persentase Diskon Member'
                      : 'Nominal Potongan Member',
                  prefixText: isPercent ? null : 'Rp ',
                  suffixText: isPercent ? '%' : null,
                  hintText: isPercent ? '0' : 'Contoh: 5.000',
                  helperText:
                      'Otomatis diterapkan saat member ini dipilih di kasir',
                  helperMaxLines: 2,
                ),
                validator: (value) {
                  final trimmed = (value ?? '').trim();
                  if (trimmed.isEmpty) return null;
                  final parsed = isPercent
                      ? double.tryParse(trimmed.replaceAll(',', '.'))
                      : ThousandsSeparatorInputFormatter.parseToDouble(trimmed);
                  if (parsed == null || parsed < 0) {
                    return 'Masukkan angka potongan yang valid';
                  }
                  if (isPercent && parsed > 100) {
                    return 'Persentase diskon maksimal 100%';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving
              ? null
              : () {
                  FocusScope.of(context).unfocus();
                  Navigator.pop(context);
                },
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
