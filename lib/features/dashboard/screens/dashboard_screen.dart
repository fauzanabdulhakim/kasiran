import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/models/product.dart';
import '../../../core/models/transaction.dart';
import '../../../core/providers/dashboard_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive_helper.dart';
import '../../reports/widgets/transaction_detail_dialog.dart';
import '../widgets/stat_card.dart';

/// Dashboard Screen - Ringkasan statistik bisnis responsif (HP hingga Tablet 12")
class DashboardScreen extends StatefulWidget {
  final Function(int) onRequestTabChange;

  const DashboardScreen({super.key, required this.onRequestTabChange});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DashboardProvider>().loadDashboardData();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Consumer<DashboardProvider>(
          builder: (context, dashboard, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPad =
                    ResponsiveHelper.horizontalPadding(constraints.maxWidth);
                final isWideTablet = constraints.maxWidth >= 840;

                if (dashboard.isLoading && !dashboard.hasLoaded) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (dashboard.error != null && !dashboard.hasLoaded) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Gagal memuat ringkasan dashboard',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => dashboard.loadDashboardData(),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => dashboard.loadDashboardData(),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      16,
                      horizontalPad,
                      32,
                    ),
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 20),
                      _buildStatsRow(constraints.maxWidth, dashboard),
                      const SizedBox(height: 24),
                      if (isWideTablet && dashboard.lowStockProducts.isNotEmpty)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildSectionTitle(
                                    context,
                                    'Stok Menipis',
                                    Icons.warning_amber_rounded,
                                    Colors.orange,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildLowStockList(
                                    context,
                                    dashboard.lowStockProducts,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildRecentTransactionsHeader(
                                    context,
                                    dashboard.recentTransactions.length,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildRecentTransactions(
                                    context,
                                    dashboard.recentTransactions,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        if (dashboard.lowStockProducts.isNotEmpty) ...[
                          _buildSectionTitle(
                            context,
                            'Stok Menipis',
                            Icons.warning_amber_rounded,
                            Colors.orange,
                          ),
                          const SizedBox(height: 12),
                          _buildLowStockList(
                            context,
                            dashboard.lowStockProducts,
                          ),
                          const SizedBox(height: 24),
                        ],
                        _buildRecentTransactionsHeader(
                          context,
                          dashboard.recentTransactions.length,
                        ),
                        const SizedBox(height: 12),
                        _buildRecentTransactions(
                          context,
                          dashboard.recentTransactions,
                        ),
                      ],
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

  Widget _buildHeader(BuildContext context) {
    final storeName = context.select<SettingsProvider, String>(
      (s) => s.storeName ?? 'Toko Saya',
    );
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Halo, $storeName',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  /// Kartu statistik berbasis Row/Wrap yang bebas RenderFlex overflow pada semua ukuran layar & font scaling
  Widget _buildStatsRow(double maxWidth, DashboardProvider dashboard) {
    final cards = [
      StatCard(
        title: 'Penjualan Hari Ini',
        value: _currencyFormat.format(dashboard.todaySales),
        icon: Icons.payments_outlined,
        color: Colors.green,
      ),
      StatCard(
        title: 'Transaksi Hari Ini',
        value: dashboard.todayTransactions.toString(),
        icon: Icons.receipt_long_outlined,
        color: AppTheme.primaryColor,
      ),
      StatCard(
        title: 'Stok Menipis',
        value: dashboard.lowStockProducts.length.toString(),
        icon: Icons.warning_amber_rounded,
        color: Colors.orange,
      ),
    ];

    if (maxWidth >= 600) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentTransactionsHeader(
    BuildContext context,
    int transactionCount,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'Transaksi Terbaru',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$transactionCount transaksi',
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
  ) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildLowStockList(BuildContext context, List<Product> products) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: products.take(5).map((product) {
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(
              product.name,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              'Sisa stok: ${product.stock}',
              style: const TextStyle(
                color: Color(0xFFD97706),
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: Icon(
              Icons.chevron_right,
              color: colorScheme.onSurfaceVariant,
            ),
            onTap: () => widget.onRequestTabChange(2),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRecentTransactions(
    BuildContext context,
    List<Transaction> transactions,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    if (transactions.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Belum ada transaksi hari ini',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      );
    }

    return Column(
      children: transactions.map((tx) {
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(
              tx.transactionId,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              DateFormat('dd MMM, HH:mm', 'id_ID').format(tx.timestamp),
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
            trailing: Text(
              _currencyFormat.format(tx.total),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (_) => TransactionDetailDialog(transaction: tx),
              );
            },
          ),
        );
      }).toList(),
    );
  }
}
