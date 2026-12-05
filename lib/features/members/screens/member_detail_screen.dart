import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/models/customer.dart';
import '../../../core/models/transaction.dart' as model;
import '../../../core/providers/customer_provider.dart';
import '../../../core/services/transaction_service.dart';
import '../../../core/utils/responsive_helper.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../reports/widgets/transaction_detail_dialog.dart';
import 'members_screen.dart';

/// Detail Member Screen - Bebas overflow ToggleButtons & menggunakan SliverList
class MemberDetailScreen extends StatefulWidget {
  final Customer customer;

  const MemberDetailScreen({super.key, required this.customer});

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen> {
  final TransactionService _transactionService = TransactionService();
  final NumberFormat _currency = NumberFormat('#,###', 'id_ID');

  List<model.Transaction> _transactions = [];
  bool _isLoading = true;
  String _selectedPeriodKey = '1m';
  late Customer _customer;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadTransactions();
      }
    });
  }

  Future<void> _editMember() async {
    final updated = await showDialog<Customer>(
      context: context,
      builder: (_) => AddEditMemberDialog(
        customer: _customer,
        provider: context.read<CustomerProvider>(),
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _customer = updated;
      });
      SnackBarUtils.showSuccess(context, 'Data & potongan member diperbarui');
    }
  }

  DateTimeRange _getSelectedPeriodRange() {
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

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    try {
      final range = _getSelectedPeriodRange();
      _transactions = await _transactionService.getAllTransactions(
        startDate: range.start,
        endDate: range.end,
        customerId: widget.customer.id,
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  String _safeInitial(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final hPad =
                ResponsiveHelper.horizontalPadding(constraints.maxWidth);

            return RefreshIndicator(
              onRefresh: _loadTransactions,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.arrow_back),
                                      onPressed: () => Navigator.pop(context),
                                      tooltip: 'Kembali',
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Detail Member',
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _editMember,
                                      child: const Text('Edit'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 22,
                                          child: Text(
                                            _safeInitial(_customer.name),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _customer.name,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              if (_customer.phone != null)
                                                Text(
                                                  _customer.phone!,
                                                  style: TextStyle(
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                                ),
                                              const SizedBox(height: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _customer.hasDiscount
                                                      ? const Color(0xFF2E7D32)
                                                      : colorScheme
                                                          .surfaceContainerHighest,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  _customer.hasDiscount
                                                      ? 'Potongan Member: ${_customer.discountLabel}'
                                                      : 'Potongan Member: Belum diatur',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: _customer.hasDiscount
                                                        ? const Color(
                                                            0xFFFFFFFF)
                                                        : colorScheme
                                                            .onSurfaceVariant,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 14),
                              // Baris tab periode 1 baris utuh (tanpa centang aktif, konsisten dengan MembersScreen)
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
                                                _loadTransactions();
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
                    ),
                  ),
                  if (_isLoading)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_transactions.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Tidak ada transaksi pada periode ini',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 24),
                      sliver: SliverList.builder(
                        itemCount: _transactions.length,
                        itemBuilder: (context, index) {
                          final t = _transactions[index];
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  onTap: () {
                                    showDialog<void>(
                                      context: context,
                                      builder: (_) => TransactionDetailDialog(
                                        transaction: t,
                                      ),
                                    );
                                  },
                                  title: Text(
                                    t.transactionId,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    DateFormat('dd MMM yyyy, HH:mm', 'id_ID')
                                        .format(t.timestamp),
                                  ),
                                  trailing: Text(
                                    'Rp ${_currency.format(t.total)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: colorScheme.primary,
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
              ),
            );
          },
        ),
      ),
    );
  }
}
