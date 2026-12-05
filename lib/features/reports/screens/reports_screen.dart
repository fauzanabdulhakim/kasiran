import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/report_provider.dart';
import '../../../core/utils/responsive_helper.dart';
import '../../dashboard/widgets/stat_card.dart';
import '../widgets/transaction_detail_dialog.dart';

/// Reports Screen - Layar laporan penjualan berbasis ReportProvider + SliverList virtualization
class ReportsScreen extends StatefulWidget {
  final bool showBackButton;

  const ReportsScreen({super.key, this.showBackButton = false});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _customerSearchController =
      TextEditingController();
  final NumberFormat _currency = NumberFormat('#,###', 'id_ID');

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ReportProvider>().loadReport();
      }
    });
  }

  @override
  void dispose() {
    _customerSearchController.dispose();
    super.dispose();
  }

  Future<void> _selectDateRange(ReportProvider provider) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final minDate = DateTime(2020);

    var start = DateTime(
      provider.startDate.year,
      provider.startDate.month,
      provider.startDate.day,
    );
    var end = DateTime(
      provider.endDate.year,
      provider.endDate.month,
      provider.endDate.day,
    );
    if (start.isBefore(minDate)) start = minDate;
    if (end.isAfter(today)) end = today;
    if (start.isAfter(end)) start = end;

    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: minDate,
      lastDate: today,
      initialDateRange: DateTimeRange(start: start, end: end),
    );

    if (picked != null && mounted) {
      provider.setPeriod(
        'custom',
        customStart: picked.start,
        customEnd: picked.end,
      );
    }
  }

  Color _avatarColorFor(String name) {
    const palette = [
      Colors.blue,
      Colors.teal,
      Colors.indigo,
      Colors.deepOrange,
      Colors.purple,
      Colors.green,
    ];
    final hash = name.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return palette[hash % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Consumer<ReportProvider>(
          builder: (context, report, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final hPad =
                    ResponsiveHelper.horizontalPadding(constraints.maxWidth);
                final isWide = constraints.maxWidth >= 840;
                final summary = report.summary;

                return RefreshIndicator(
                  onRefresh: () => report.loadReport(),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header tunggal (bebas double header)
                              Row(
                                children: [
                                  if (widget.showBackButton) ...[
                                    IconButton(
                                      icon: const Icon(Icons.arrow_back),
                                      onPressed: () => Navigator.pop(context),
                                      tooltip: 'Kembali',
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(
                                    child: Text(
                                      'Laporan',
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // Baris tab periode (tanpa centang aktif) + ikon Pilih Tanggal sejajar di kanan Bulan Ini
                              Row(
                                children: [
                                  Expanded(
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: [
                                          ChoiceChip(
                                            label: const Text('Hari Ini'),
                                            selected:
                                                report.selectedPeriod == 'today',
                                            showCheckmark: false,
                                            visualDensity: VisualDensity.compact,
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.shrinkWrap,
                                            labelPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            onSelected: (_) =>
                                                report.setPeriod('today'),
                                          ),
                                          const SizedBox(width: 6),
                                          ChoiceChip(
                                            label: const Text('7 Hari'),
                                            selected:
                                                report.selectedPeriod == 'week',
                                            showCheckmark: false,
                                            visualDensity: VisualDensity.compact,
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.shrinkWrap,
                                            labelPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            onSelected: (_) =>
                                                report.setPeriod('week'),
                                          ),
                                          const SizedBox(width: 6),
                                          ChoiceChip(
                                            label: const Text('Bulan Ini'),
                                            selected:
                                                report.selectedPeriod == 'month',
                                            showCheckmark: false,
                                            visualDensity: VisualDensity.compact,
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.shrinkWrap,
                                            labelPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            onSelected: (_) =>
                                                report.setPeriod('month'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    tooltip: 'Pilih Tanggal',
                                    onPressed: () => _selectDateRange(report),
                                    style: IconButton.styleFrom(
                                      backgroundColor:
                                          report.selectedPeriod == 'custom'
                                              ? colorScheme.primary
                                              : null,
                                      foregroundColor:
                                          report.selectedPeriod == 'custom'
                                              ? const Color(0xFFFFFFFF)
                                              : colorScheme.onSurface,
                                      side: BorderSide(
                                        color: report.selectedPeriod == 'custom'
                                            ? colorScheme.primary
                                            : colorScheme.outline,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(Icons.date_range),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 18),

                              // Kartu Ringkasan adaptif (2 kolom HP, 4 kolom Tablet)
                              Text(
                                'Ringkasan',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (isWide)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: StatCard(
                                        title: 'Total Penjualan',
                                        value:
                                            'Rp ${_currency.format(summary['totalSales'] ?? 0)}',
                                        icon: Icons.payments_outlined,
                                        color: Colors.green,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: StatCard(
                                        title: 'Transaksi',
                                        value:
                                            '${summary['transactionCount'] ?? 0}',
                                        icon: Icons.receipt_long_outlined,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: StatCard(
                                        title: 'Potongan',
                                        value:
                                            'Rp ${_currency.format(summary['totalDiscount'] ?? 0)}',
                                        icon: Icons.discount_outlined,
                                        color: Colors.orange,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: StatCard(
                                        title: 'Rata-rata',
                                        value:
                                            'Rp ${_currency.format(summary['averageTransaction'] ?? 0)}',
                                        icon: Icons.analytics_outlined,
                                        color: Colors.purple,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: StatCard(
                                            title: 'Total Penjualan',
                                            value:
                                                'Rp ${_currency.format(summary['totalSales'] ?? 0)}',
                                            icon: Icons.payments_outlined,
                                            color: Colors.green,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: StatCard(
                                            title: 'Transaksi',
                                            value:
                                                '${summary['transactionCount'] ?? 0}',
                                            icon: Icons.receipt_long_outlined,
                                            color: Colors.blue,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: StatCard(
                                            title: 'Potongan',
                                            value:
                                                'Rp ${_currency.format(summary['totalDiscount'] ?? 0)}',
                                            icon: Icons.discount_outlined,
                                            color: Colors.orange,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: StatCard(
                                            title: 'Rata-rata',
                                            value:
                                                'Rp ${_currency.format(summary['averageTransaction'] ?? 0)}',
                                            icon: Icons.analytics_outlined,
                                            color: Colors.purple,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),

                              const SizedBox(height: 22),

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Daftar Transaksi',
                                      style:
                                          theme.textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${report.transactions.length} transaksi',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Pencarian nama pelanggan (dengan debounce 300ms di ReportProvider)
                              TextField(
                                controller: _customerSearchController,
                                decoration: InputDecoration(
                                  hintText: 'Cari nama pelanggan...',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _customerSearchController
                                          .text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            _customerSearchController.clear();
                                            setState(() {});
                                            report.setCustomerQueryDebounced('');
                                          },
                                        )
                                      : null,
                                ),
                                onChanged: (value) {
                                  setState(() {});
                                  report.setCustomerQueryDebounced(value);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (report.isLoading && report.transactions.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (report.transactions.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.receipt_long,
                                    size: 60,
                                    color: colorScheme.onSurfaceVariant
                                        .withValues(alpha: 0.45),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Tidak ada transaksi pada periode ini',
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        // SliverList.builder untuk lazy virtualization 60/120fps
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 24),
                          sliver: SliverList.builder(
                            itemCount: report.transactions.length,
                            itemBuilder: (context, index) {
                              final tx = report.transactions[index];
                              final rawName =
                                  (tx.customerName ?? '').trim().isEmpty
                                      ? 'Umum'
                                      : tx.customerName!.trim();
                              final initial = rawName[0].toUpperCase();

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  onTap: () {
                                    showDialog<void>(
                                      context: context,
                                      builder: (_) =>
                                          TransactionDetailDialog(
                                        transaction: tx,
                                      ),
                                    );
                                  },
                                  leading: SizedBox(
                                    width: 52,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        CircleAvatar(
                                          backgroundColor:
                                              _avatarColorFor(rawName),
                                          radius: 16,
                                          child: Text(
                                            initial,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          rawName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            // Fix kontras Dark Mode (sebelumnya hardcoded Colors.black)
                                            color: colorScheme.onSurface,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  title: Text(
                                    tx.transactionId,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    DateFormat('dd MMM yyyy, HH:mm', 'id_ID')
                                        .format(tx.timestamp),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  trailing: Text(
                                    'Rp ${_currency.format(tx.total)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: colorScheme.primary,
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
            );
          },
        ),
      ),
    );
  }
}
