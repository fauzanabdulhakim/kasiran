import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/models/financial_transaction.dart';
import '../../../core/providers/financial_provider.dart';
import '../../../core/utils/responsive_helper.dart';

/// Category Breakdown Screen
/// Menampilkan breakdown transaksi per kategori dengan pie chart (aman dari NaN% & toggle selalu aktif)
class CategoryBreakdownScreen extends StatefulWidget {
  const CategoryBreakdownScreen({super.key});

  @override
  State<CategoryBreakdownScreen> createState() =>
      _CategoryBreakdownScreenState();
}

class _CategoryBreakdownScreenState extends State<CategoryBreakdownScreen> {
  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  String _selectedType = 'expense';
  Map<String, double>? _categoryData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        _loadData();
      }
    });
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final provider = context.read<FinancialProvider>();
      final data = await provider.getSummaryByCategory(type: _selectedType);
      if (mounted) {
        setState(() {
          _categoryData = data;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPad =
                ResponsiveHelper.horizontalPadding(constraints.maxWidth);
            final isWide = constraints.maxWidth >= 840;

            return Column(
              children: [
                // Header dengan tombol kembali
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    12,
                    horizontalPad,
                    8,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                        tooltip: 'Kembali',
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Breakdown Kategori',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

                // Toggle Pemasukan / Pengeluaran SELALU tampil agar user tidak terjebak di empty state
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: 8,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: _buildTypeToggle(context),
                  ),
                ),

                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _categoryData == null || _categoryData!.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.pie_chart_outline,
                                      size: 64,
                                      color: colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.5),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _selectedType == 'income'
                                          ? 'Belum ada data pemasukan pada periode ini'
                                          : 'Belum ada data pengeluaran pada periode ini',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : isWide
                              ? Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: horizontalPad,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 5,
                                        child: _buildPieChart(
                                          context,
                                          _categoryData!,
                                        ),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        flex: 6,
                                        child: SingleChildScrollView(
                                          child: _buildCategoryList(
                                            context,
                                            _categoryData!,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView(
                                  padding: EdgeInsets.fromLTRB(
                                    horizontalPad,
                                    12,
                                    horizontalPad,
                                    24,
                                  ),
                                  children: [
                                    _buildPieChart(context, _categoryData!),
                                    const SizedBox(height: 24),
                                    _buildCategoryList(context, _categoryData!),
                                  ],
                                ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTypeToggle(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () {
                  if (_selectedType == 'income') return;
                  setState(() => _selectedType = 'income');
                  _loadData();
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _selectedType == 'income'
                        ? Colors.green
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Pemasukan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _selectedType == 'income'
                          ? Colors.white
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: () {
                  if (_selectedType == 'expense') return;
                  setState(() => _selectedType = 'expense');
                  _loadData();
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _selectedType == 'expense'
                        ? Colors.red
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Pengeluaran',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _selectedType == 'expense'
                          ? Colors.white
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChart(
    BuildContext context,
    Map<String, double> categoryData,
  ) {
    final total =
        categoryData.values.fold<double>(0, (sum, value) => sum + value);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Total: ${_currencyFormat.format(total)}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (total <= 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'Nominal total adalah Rp 0',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              )
            else
              SizedBox(
                height: 240,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 56,
                    sections: _generatePieChartSections(categoryData, total),
                    pieTouchData: PieTouchData(
                      touchCallback: (FlTouchEvent event, pieTouchResponse) {},
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _generatePieChartSections(
    Map<String, double> categoryData,
    double total,
  ) {
    // Palet warna solid tegas (tanpa cyan, neon, light, maupun pastel)
    const colors = [
      Color(0xFF246FAA),
      Color(0xFFD97706),
      Color(0xFF5E35B1),
      Color(0xFF2E7D32),
      Color(0xFFC62828),
      Color(0xFF283593),
      Color(0xFF6D4C41),
      Color(0xFF37474F),
    ];

    int colorIndex = 0;
    return categoryData.entries.map((entry) {
      final percentage = total > 0 ? (entry.value / total * 100) : 0.0;
      final color = colors[colorIndex % colors.length];
      colorIndex++;

      return PieChartSectionData(
        color: color,
        value: entry.value > 0 ? entry.value : 0.01,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 76,
        titleStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildCategoryList(
    BuildContext context,
    Map<String, double> categoryData,
  ) {
    final total =
        categoryData.values.fold<double>(0, (sum, value) => sum + value);
    final sortedEntries = categoryData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final colorScheme = Theme.of(context).colorScheme;

    // Palet warna solid tegas (tanpa cyan, neon, light, maupun pastel)
    const colors = [
      Color(0xFF246FAA),
      Color(0xFFD97706),
      Color(0xFF5E35B1),
      Color(0xFF2E7D32),
      Color(0xFFC62828),
      Color(0xFF283593),
      Color(0xFF6D4C41),
      Color(0xFF37474F),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detail Kategori',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        ...sortedEntries.asMap().entries.map((entry) {
          final index = entry.key;
          final data = entry.value;
          final category = FinancialCategory.getCategoryById(data.key);
          final percentage = total > 0 ? (data.value / total * 100) : 0.0;
          final color = colors[index % colors.length];

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        category?.icon ?? '💰',
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category?.name ?? data.key,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${percentage.toStringAsFixed(1)}% dari total',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currencyFormat.format(data.value),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color:
                          _selectedType == 'income' ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
