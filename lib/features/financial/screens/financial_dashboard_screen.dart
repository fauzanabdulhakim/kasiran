import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/safe_showcase.dart';
import '../../../core/providers/financial_provider.dart';
import '../../../core/models/financial_transaction.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../core/widgets/tour_guide_page.dart';
import '../services/financial_export_service.dart';
import '../widgets/date_range_filter_dialog.dart';
import '../widgets/export_preview_dialog.dart';
import 'add_edit_financial_screen.dart';
import 'category_breakdown_screen.dart';

/// Financial Dashboard Screen
/// Dashboard untuk manajemen keuangan
class FinancialDashboardScreen extends StatefulWidget {
  final bool showBackButton;

  const FinancialDashboardScreen({super.key, this.showBackButton = false});

  @override
  State<FinancialDashboardScreen> createState() =>
      _FinancialDashboardScreenState();
}

class _FinancialDashboardScreenState extends State<FinancialDashboardScreen> {
  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final _dateFormat = DateFormat('dd MMM yyyy', 'id_ID');
  bool _isInitialized = false;

  final GlobalKey _tourHeaderKey = GlobalKey();
  final GlobalKey _tourFilterKey = GlobalKey();
  final GlobalKey _tourMenuKey = GlobalKey();
  final GlobalKey _tourAddRecentTransactionKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _isInitialized = true;
      Future.microtask(() {
        if (mounted) {
          context.read<FinancialProvider>().initialize();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTablet = MediaQuery.of(context).size.width > 900;
    final padding = isTablet ? 32.0 : 16.0;

    return TourGuidePage(
      pageId: 'financial_dashboard_screen',
      steps: [
        _tourHeaderKey,
        _tourFilterKey,
        _tourMenuKey,
        _tourAddRecentTransactionKey,
      ],
      child: Scaffold(
        body: SafeArea(
          child: Consumer<FinancialProvider>(
            builder: (context, provider, _) {
              if (provider.isLoading && provider.transactions.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              return Column(
                children: [
                  // Header dengan tombol kembali opsional (bebas double header)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      padding,
                      12,
                      padding,
                      12,
                    ),
                    child: Row(
                      children: [
                        if (widget.showBackButton) ...[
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
                          child: Showcase(
                            key: _tourHeaderKey,
                            title: 'Keuangan',
                            description:
                                'Pantau pemasukan, pengeluaran, dan riwayat transaksi keuangan.',
                            child: Text(
                              'Keuangan',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: isTablet ? 32 : null,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        Showcase(
                          key: _tourFilterKey,
                          title: 'Filter Periode',
                          description:
                              'Atur rentang tanggal untuk memfilter transaksi keuangan.',
                          child: IconButton(
                            icon: Icon(
                              Icons.date_range,
                              size: isTablet ? 28 : 24,
                            ),
                            onPressed: _showDateRangeDialog,
                            tooltip: 'Filter Periode',
                          ),
                        ),
                        Showcase(
                          key: _tourMenuKey,
                          title: 'Menu Aksi',
                          description:
                              'Akses aksi seperti breakdown kategori dan export laporan.',
                          child: IconButton(
                            icon: Icon(
                              Icons.more_horiz,
                              size: isTablet ? 28 : 24,
                            ),
                            onPressed: _showActionSheet,
                            tooltip: 'Menu',
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Scrollable content
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => provider.initialize(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          padding,
                          0,
                          padding,
                          padding,
                        ),
                        child: Column(
                          children: [
                            if (provider.error != null) ...[
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Sebagian data keuangan gagal dimuat.',
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => provider.initialize(),
                                        child: const Text('Coba Lagi'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],

                            // Summary Cards
                            _buildSummaryCards(provider, isDark, isTablet),

                            const SizedBox(height: 24),

                            // Recent Transactions with button
                            _buildTransactionsList(provider, isDark, isTablet),

                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
          },
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCards(
    FinancialProvider provider,
    bool isDark,
    bool isTablet,
  ) {
    final summary = provider.summary;

    if (summary == null) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        // Main Summary Card
        Card(
          elevation: isDark ? 0 : 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: EdgeInsets.all(isTablet ? 28 : 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: summary.isProfitable
                  ? const Color(0xFF2E7D32)
                  : summary.isLoss
                  ? const Color(0xFFC62828)
                  : const Color(0xFF424242),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Laba/Rugi',
                        style: TextStyle(
                          color: const Color(0xFFFFFFFF),
                          fontSize: isTablet ? 18 : 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 16 : 12,
                        vertical: isTablet ? 8 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFFFF).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${(summary.profitMargin.isFinite ? summary.profitMargin : 0.0).toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: const Color(0xFFFFFFFF),
                          fontSize: isTablet ? 15 : 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isTablet ? 16 : 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _currencyFormat.format(
                      summary.profit.isFinite ? summary.profit.abs() : 0.0,
                    ),
                    style: TextStyle(
                      color: const Color(0xFFFFFFFF),
                      fontSize: isTablet ? 40 : 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary.isProfitable
                      ? 'Keuntungan'
                      : summary.isLoss
                      ? 'Kerugian'
                      : 'Break Even',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: isTablet ? 16 : 14,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Income & Expense Cards
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                icon: Icons.arrow_circle_up,
                iconColor: Colors.green,
                title: 'Pemasukan',
                amount: summary.totalIncome,
                isDark: isDark,
                isTablet: isTablet,
              ),
            ),
            SizedBox(width: isTablet ? 16 : 12),
            Expanded(
              child: _buildMetricCard(
                icon: Icons.arrow_circle_down,
                iconColor: Colors.red,
                title: 'Pengeluaran',
                amount: summary.totalExpense,
                isDark: isDark,
                isTablet: isTablet,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required double amount,
    required bool isDark,
    required bool isTablet,
  }) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(isTablet ? 20 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 4,
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: isTablet ? 14 : 12),
            Text(
              title,
              style: TextStyle(
                fontSize: isTablet ? 14 : 12,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            SizedBox(height: isTablet ? 6 : 4),
            Text(
              _currencyFormat.format(amount),
              style: TextStyle(
                fontSize: isTablet ? 22 : 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsList(
    FinancialProvider provider,
    bool isDark,
    bool isTablet,
  ) {
    final transactions = provider.filteredTransactions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Transaksi Terkini',
                style: TextStyle(
                  fontSize: isTablet ? 22 : 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? const Color(0xFFFFFFFF)
                      : const Color(0xFF000000),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            if (provider.startDate != null)
              TextButton(
                onPressed: provider.clearFilters,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Reset'),
              ),
            if (provider.startDate != null) const SizedBox(width: 4),
            Showcase(
              key: _tourAddRecentTransactionKey,
              title: 'Tambah Transaksi',
              description:
                  'Tap tombol ini untuk menambahkan transaksi baru ke daftar transaksi terkini.',
              child: ElevatedButton.icon(
                onPressed: () => _navigateToAdd(null),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (transactions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: isTablet ? 80 : 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada transaksi',
                      style: TextStyle(
                        fontSize: isTablet ? 18 : 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...transactions.map(
            (transaction) =>
                _buildTransactionItem(transaction, isDark, isTablet),
          ),
      ],
    );
  }

  Widget _buildTransactionItem(
    FinancialTransaction transaction,
    bool isDark,
    bool isTablet,
  ) {
    final category = FinancialCategory.getCategoryById(transaction.category);
    final isIncome = transaction.isIncome;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: EdgeInsets.all(isTablet ? 16 : 12),
        leading: Container(
          width: isTablet ? 60 : 56,
          height: isTablet ? 60 : 56,
          padding: EdgeInsets.all(isTablet ? 8 : 8),
          decoration: BoxDecoration(
            color: (isIncome ? Colors.green : Colors.red).withValues(
              alpha: 0.1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              category?.icon ?? '💰',
              style: TextStyle(fontSize: isTablet ? 28 : 24),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        title: Text(
          transaction.description,
          style: TextStyle(
            fontSize: isTablet ? 17 : 15,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              category?.name ?? transaction.category,
              style: TextStyle(
                fontSize: isTablet ? 14 : 12,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _dateFormat.format(transaction.date),
              style: TextStyle(
                fontSize: isTablet ? 13 : 12,
                color: isDark ? Colors.grey.shade500 : Colors.grey.shade500,
              ),
            ),
          ],
        ),
        trailing: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isTablet ? 180 : 132),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _currencyFormat.format(transaction.amount),
                style: TextStyle(
                  fontSize: isTablet ? 17 : 14,
                  fontWeight: FontWeight.bold,
                  color: isIncome
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFC62828),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                isIncome ? 'Masuk' : 'Keluar',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isIncome
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFC62828),
                ),
              ),
            ],
          ),
        ),
        onTap: () => _showTransactionOptions(transaction),
      ),
    );
  }

  Future<void> _showTransactionOptions(FinancialTransaction transaction) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit'),
              onTap: () => Navigator.pop(sheetContext, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Color(0xFFC62828)),
              title: const Text(
                'Hapus',
                style: TextStyle(color: Color(0xFFC62828)),
              ),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Batal'),
              onTap: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;
    if (action == 'edit') {
      await _navigateToAdd(null, transaction: transaction);
    } else if (action == 'delete') {
      await _confirmDelete(transaction);
    }
  }

  Future<void> _confirmDelete(FinancialTransaction transaction) async {
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: const Text('Transaksi yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    try {
      await context.read<FinancialProvider>().deleteTransaction(transaction.id);
      if (!mounted) return;

      // Delay sedikit untuk pastikan UI sudah stabil
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;

      SnackBarUtils.showSuccess(context, 'Transaksi berhasil dihapus');
    } catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(context, 'Error: $e');
    }
  }

  Future<void> _showDateRangeDialog() async {
    if (!mounted) return;
    final provider = context.read<FinancialProvider>();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => DateRangeFilterDialog(
        initialStartDate: provider.startDate,
        initialEndDate: provider.endDate,
      ),
    );

    if (result != null && mounted) {
      if (result['clear'] == true) {
        provider.clearFilters();
        SnackBarUtils.showInfo(context, 'Filter dihapus');
      } else if (result['startDate'] != null && result['endDate'] != null) {
        provider.setDateRange(result['startDate'], result['endDate']);
        SnackBarUtils.showSuccess(context, 'Filter periode diterapkan');
      }
    }
  }

  Future<void> _showActionSheet() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(sheetContext).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(sheetContext).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              Text(
                'Aksi Keuangan',
                style: Theme.of(sheetContext)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      context: sheetContext,
                      icon: Icons.pie_chart_rounded,
                      label: 'Breakdown',
                      color: const Color(0xFF5E35B1),
                      onTap: () => Navigator.pop(sheetContext, 'breakdown'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildActionButton(
                      context: sheetContext,
                      icon: Icons.file_download_outlined,
                      label: 'Export',
                      color: const Color(0xFF2E7D32),
                      onTap: () => Navigator.pop(sheetContext, 'export'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );

    if (!mounted || action == null) return;
    if (action == 'breakdown') {
      _navigateToBreakdown();
    } else if (action == 'export') {
      await _showExportDialog();
    }
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Theme.of(context).cardTheme.color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color, width: 1.2),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFFFFFFFF), size: 26),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToBreakdown() {
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CategoryBreakdownScreen()),
    );
  }

  Future<void> _showExportDialog() async {
    final provider = context.read<FinancialProvider>();

    final exportType = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Laporan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.text_snippet),
              title: const Text('Export ke CSV'),
              onTap: () => Navigator.pop(context, 'csv'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Export ke PDF'),
              onTap: () => Navigator.pop(context, 'pdf'),
            ),
          ],
        ),
      ),
    );

    if (exportType != null && mounted) {
      _performExport(exportType, provider);
    }
  }

  Future<void> _performExport(String type, FinancialProvider provider) async {
    if (!mounted) return;

    // Validasi data
    if (provider.summary == null) {
      SnackBarUtils.showWarning(context, 'Belum ada data untuk diexport');
      return;
    }

    if (provider.transactions.isEmpty) {
      SnackBarUtils.showWarning(context, 'Belum ada transaksi untuk diexport');
      return;
    }

    try {
      SnackBarUtils.showLoading(context, 'Mengexport laporan...');

      final exportService = FinancialExportService();
      final fileName =
          'laporan_keuangan_${DateTime.now().millisecondsSinceEpoch}';

      // Export file & salin otomatis ke folder publik Download/KasiranPOS
      final exportResult = await exportService.exportReport(
        type: type,
        transactions: provider.filteredTransactions.isNotEmpty
            ? provider.filteredTransactions
            : provider.transactions,
        summary: provider.summary!,
        fileName: fileName,
      );

      if (!mounted) return;
      SnackBarUtils.hide(context);

      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;

      // Show preview dialog
      await showDialog(
        context: context,
        builder: (context) => ExportPreviewDialog(
          file: exportResult.file,
          fileType: exportResult.fileType,
          displayLocation: exportResult.displayLocation,
          savedToDownloads: exportResult.savedToDownloads,
        ),
      );
    } catch (e, stackTrace) {
      if (!mounted) return;
      SnackBarUtils.hide(context);
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;

      // Show detailed error
      SnackBarUtils.showError(context, 'Gagal export: ${e.toString()}');

      // Print to console for debugging
      debugPrint('Export error: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  Future<void> _navigateToAdd(
    String? type, {
    FinancialTransaction? transaction,
  }) async {
    if (!mounted) return;

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddEditFinancialScreen(initialType: type, transaction: transaction),
      ),
    );

    // Tampilkan snackbar setelah kembali ke dashboard
    if (result != null && mounted) {
      // Delay kecil untuk pastikan UI sudah stabil
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;

      if (result['success'] == true) {
        SnackBarUtils.showSuccess(context, result['message'] ?? 'Berhasil');
      }
    }
  }
}
