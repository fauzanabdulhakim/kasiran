import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/providers/financial_provider.dart';
import '../../../core/models/financial_transaction.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/snackbar_utils.dart';

/// Add/Edit Financial Transaction Screen
class AddEditFinancialScreen extends StatefulWidget {
  final String? initialType;
  final FinancialTransaction? transaction;

  const AddEditFinancialScreen({
    super.key,
    this.initialType,
    this.transaction,
  });

  @override
  State<AddEditFinancialScreen> createState() => _AddEditFinancialScreenState();
}

class _AddEditFinancialScreenState extends State<AddEditFinancialScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  
  String _selectedType = 'income';
  String? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    
    if (widget.transaction != null) {
      // Edit mode
      final transaction = widget.transaction!;
      _selectedType = transaction.type;
      _selectedCategory = transaction.category;
      _descriptionController.text = transaction.description;
      _amountController.text =
          ThousandsSeparatorInputFormatter.formatNumber(transaction.amount);
      _notesController.text = transaction.notes ?? '';
      _selectedDate = transaction.date;
    } else if (widget.initialType != null) {
      // Add mode with predefined type
      _selectedType = widget.initialType!;
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEdit = widget.transaction != null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
            // Header with back button
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    if (Navigator.of(context).canPop()) {
                      Navigator.pop(context);
                    }
                  },
                  tooltip: 'Kembali',
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isEdit ? 'Edit Transaksi' : 'Tambah Transaksi',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Type Selection
            _buildTypeSelection(isDark),
            
            const SizedBox(height: 20),
            
            // Category Selection
            _buildCategorySelection(isDark),
            
            const SizedBox(height: 20),
            
            // Description
            _buildTextField(
              controller: _descriptionController,
              label: 'Deskripsi',
              hint: 'Contoh: Penjualan produk',
              icon: Icons.description,
              isDark: isDark,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Deskripsi harus diisi';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 16),
            
            // Amount (otomatis terformat dengan pemisah ribuan titik: 1.000, 2.500, dst.)
            _buildTextField(
              controller: _amountController,
              label: 'Jumlah',
              hint: 'Contoh: 2.500',
              icon: Icons.money,
              isDark: isDark,
              keyboardType: TextInputType.number,
              inputFormatters: [
                ThousandsSeparatorInputFormatter(),
              ],
              prefix: 'Rp ',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Jumlah harus diisi';
                }
                final parsed = ThousandsSeparatorInputFormatter.parseToDouble(
                  value,
                );
                if (parsed == null || parsed <= 0) {
                  return 'Jumlah harus lebih dari Rp 0';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 16),
            
            // Date
            _buildDatePicker(isDark),
            
            const SizedBox(height: 16),
            
            // Notes (Optional)
            _buildTextField(
              controller: _notesController,
              label: 'Catatan (Opsional)',
              hint: 'Tambahkan catatan...',
              icon: Icons.note,
              isDark: isDark,
              maxLines: 3,
            ),
            
            const SizedBox(height: 32),
            
            // Submit Button
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      isEdit ? 'Update' : 'Simpan',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

  Widget _buildTypeSelection(bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tipe Transaksi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedType = 'income';
                        _selectedCategory = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _selectedType == 'income'
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedType == 'income'
                              ? Colors.green
                              : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.arrow_circle_up,
                            color: _selectedType == 'income' ? Colors.green : Colors.grey,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Pemasukan',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _selectedType == 'income'
                                  ? Colors.green
                                  : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedType = 'expense';
                        _selectedCategory = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _selectedType == 'expense'
                            ? Colors.red.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedType == 'expense'
                              ? Colors.red
                              : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.arrow_circle_down,
                            color: _selectedType == 'expense' ? Colors.red : Colors.grey,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Pengeluaran',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _selectedType == 'expense'
                                  ? Colors.red
                                  : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySelection(bool isDark) {
    final categories = FinancialCategory.getCategoriesByType(_selectedType);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kategori',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                const double spacing = 10;
                final int columns = constraints.maxWidth >= 520 ? 4 : 2;
                final double itemWidth =
                    (constraints.maxWidth - (spacing * (columns - 1))) /
                        columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: categories.map((category) {
                    final isSelected = _selectedCategory == category.id;
                    return SizedBox(
                      width: itemWidth,
                      child: Material(
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedCategory = category.id;
                            });
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.outline,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Text(
                              category.name,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? const Color(0xFFFFFFFF)
                                    : colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            if (_selectedCategory == null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Pilih kategori',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool isDark,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? prefix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: prefix,
      ),
    );
  }

  Widget _buildDatePicker(bool isDark) {
    return InkWell(
      onTap: _selectDate,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Tanggal',
        ),
        child: Text(
          DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate),
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    if (!mounted) return;

    final firstDate = DateTime(2020);
    final lastDate = DateTime.now().add(const Duration(days: 365));
    var initial = _selectedDate;
    if (initial.isBefore(firstDate)) initial = firstDate;
    if (initial.isAfter(lastDate)) initial = lastDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategory == null) {
      SnackBarUtils.showWarning(context, 'Pilih kategori terlebih dahulu');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final amount = ThousandsSeparatorInputFormatter.parseToDouble(
        _amountController.text,
      );
      if (amount == null || amount <= 0) {
        throw Exception('Jumlah harus lebih dari Rp 0');
      }
      final now = DateTime.now();

      final transaction = FinancialTransaction(
        id: widget.transaction?.id ?? const Uuid().v4(),
        type: _selectedType,
        category: _selectedCategory!,
        amount: amount,
        description: _descriptionController.text.trim(),
        date: _selectedDate,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        createdAt: widget.transaction?.createdAt ?? now,
        updatedAt: now,
      );

      final provider = context.read<FinancialProvider>();
      
      final isEdit = widget.transaction != null;
      
      if (isEdit) {
        await provider.updateTransaction(transaction);
      } else {
        await provider.addTransaction(transaction);
      }

      if (!mounted) return;

      // Tutup keyboard secara bersih sebelum menutup halaman
      FocusScope.of(context).unfocus();

      // Pop dengan result untuk ditampilkan di dashboard
      Navigator.pop(context, {
        'success': true,
        'message': isEdit
            ? 'Transaksi berhasil diupdate'
            : 'Transaksi berhasil ditambahkan',
      });
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
