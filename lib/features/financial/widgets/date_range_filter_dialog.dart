import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

/// Date Range Filter Dialog
/// Dialog untuk memilih range tanggal
class DateRangeFilterDialog extends StatefulWidget {
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;

  const DateRangeFilterDialog({
    super.key,
    this.initialStartDate,
    this.initialEndDate,
  });

  @override
  State<DateRangeFilterDialog> createState() => _DateRangeFilterDialogState();
}

class _DateRangeFilterDialogState extends State<DateRangeFilterDialog> {
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _startDate = widget.initialStartDate;
    _endDate = widget.initialEndDate;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      title: const Text('Filter Periode'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Quick filters
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildQuickFilterChip('Hari Ini', _getToday, isDark),
                _buildQuickFilterChip('Minggu Ini', _getThisWeek, isDark),
                _buildQuickFilterChip('Bulan Ini', _getThisMonth, isDark),
                _buildQuickFilterChip('Tahun Ini', _getThisYear, isDark),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 20),

            // Custom date range
            Text(
              'Atau pilih tanggal manual:',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),

            // Start Date
            InkWell(
              onTap: () => _selectStartDate(context),
              borderRadius: BorderRadius.circular(8),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Dari Tanggal',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  _startDate != null
                      ? DateFormat('dd MMM yyyy', 'id_ID').format(_startDate!)
                      : 'Pilih tanggal',
                ),
              ),
            ),

            const SizedBox(height: 12),

            // End Date
            InkWell(
              onTap: () => _selectEndDate(context),
              borderRadius: BorderRadius.circular(8),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Sampai Tanggal',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  _endDate != null
                      ? DateFormat('dd MMM yyyy', 'id_ID').format(_endDate!)
                      : 'Pilih tanggal',
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context, {'clear': true});
          },
          child: const Text('Clear'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _startDate != null && _endDate != null
              ? () {
                  Navigator.pop(context, {
                    'startDate': _startDate,
                    'endDate': _endDate,
                  });
                }
              : null,
          child: const Text('Terapkan'),
        ),
      ],
    );
  }

  Widget _buildQuickFilterChip(
    String label,
    Map<String, DateTime> Function() getDateRange,
    bool isDark,
  ) {
    return ActionChip(
      label: Text(label),
      onPressed: () {
        final range = getDateRange();
        setState(() {
          _startDate = range['start'];
          _endDate = range['end'];
        });
      },
      backgroundColor: Theme.of(context).colorScheme.surface,
    );
  }

  Map<String, DateTime> _getToday() {
    final now = DateTime.now();
    return {
      'start': DateTime(now.year, now.month, now.day),
      'end': DateTime(now.year, now.month, now.day, 23, 59, 59),
    };
  }

  Map<String, DateTime> _getThisWeek() {
    final now = DateTime.now();
    final weekday = now.weekday;
    final firstDayOfWeek = now.subtract(Duration(days: weekday - 1));
    return {
      'start': DateTime(firstDayOfWeek.year, firstDayOfWeek.month, firstDayOfWeek.day),
      'end': DateTime(now.year, now.month, now.day, 23, 59, 59),
    };
  }

  Map<String, DateTime> _getThisMonth() {
    final now = DateTime.now();
    return {
      'start': DateTime(now.year, now.month, 1),
      'end': DateTime(now.year, now.month + 1, 0, 23, 59, 59),
    };
  }

  Map<String, DateTime> _getThisYear() {
    final now = DateTime.now();
    return {
      'start': DateTime(now.year, 1, 1),
      'end': DateTime(now.year, 12, 31, 23, 59, 59),
    };
  }

  Future<void> _selectStartDate(BuildContext context) async {
    final minDate = DateTime(2020);
    final maxDate = DateTime.now().add(const Duration(days: 365));
    final effectiveLast = (_endDate != null && !_endDate!.isBefore(minDate))
        ? (_endDate!.isAfter(maxDate) ? maxDate : _endDate!)
        : DateTime.now();
    var initial = _startDate ?? DateTime.now();
    if (initial.isBefore(minDate)) initial = minDate;
    if (initial.isAfter(effectiveLast)) initial = effectiveLast;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: effectiveLast,
    );

    if (picked != null && mounted) {
      setState(() {
        _startDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final minDate = DateTime(2020);
    final maxDate = DateTime.now().add(const Duration(days: 365));
    final effectiveFirst = (_startDate != null && !_startDate!.isBefore(minDate))
        ? (_startDate!.isAfter(maxDate) ? maxDate : _startDate!)
        : minDate;
    var initial = _endDate ?? DateTime.now();
    if (initial.isBefore(effectiveFirst)) initial = effectiveFirst;
    if (initial.isAfter(maxDate)) initial = maxDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: effectiveFirst,
      lastDate: maxDate,
    );

    if (picked != null && mounted) {
      setState(() {
        _endDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      });
    }
  }
}
