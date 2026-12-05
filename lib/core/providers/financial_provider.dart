import 'package:flutter/foundation.dart';
import '../models/financial_transaction.dart';
import '../services/financial_service.dart';

/// Financial Provider
/// Provider untuk mengelola state transaksi keuangan
class FinancialProvider with ChangeNotifier {
  final FinancialService _financialService = FinancialService();

  List<FinancialTransaction> _transactions = [];
  FinancialSummary? _summary;
  bool _isLoading = false;
  bool _isDisposed = false;
  String? _error;

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  // Date range filter
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedType; // 'income', 'expense', or null for all

  // Getters
  List<FinancialTransaction> get transactions => _transactions;
  FinancialSummary? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String? get selectedType => _selectedType;

  // Get filtered transactions (menggunakan half-open interval agar 100% sinkron dengan FinancialService.getSummary)
  List<FinancialTransaction> get filteredTransactions {
    var filtered = _transactions;

    if (_selectedType != null) {
      filtered = filtered.where((t) => t.type == _selectedType).toList();
    }

    if (_startDate != null && _endDate != null) {
      final startInclusive = DateTime(
        _startDate!.year,
        _startDate!.month,
        _startDate!.day,
      );
      final endExclusive = DateTime(
        _endDate!.year,
        _endDate!.month,
        _endDate!.day + 1,
      );
      filtered = filtered.where((t) {
        return !t.date.isBefore(startInclusive) && t.date.isBefore(endExclusive);
      }).toList();
    }

    return filtered;
  }

  // Set date range filter
  void setDateRange(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    _safeNotify();
    loadSummary();
  }

  // Set type filter
  void setTypeFilter(String? type) {
    _selectedType = type;
    _safeNotify();
  }

  // Clear filters
  void clearFilters() {
    _startDate = null;
    _endDate = null;
    _selectedType = null;
    _safeNotify();
    loadSummary();
  }

  // Load all transactions
  Future<void> loadTransactions({bool silent = false}) async {
    try {
      if (!silent) {
        _isLoading = true;
        _error = null;
        _safeNotify();
      }

      _transactions = await _financialService.getAllTransactions();

      if (!silent) {
        _isLoading = false;
        _safeNotify();
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _safeNotify();
    }
  }

  // Load summary
  Future<void> loadSummary() async {
    try {
      _summary = await _financialService.getSummary(
        startDate: _startDate,
        endDate: _endDate,
      );
      _safeNotify();
    } catch (e) {
      _error = e.toString();
      _safeNotify();
    }
  }

  // Add transaction
  Future<void> addTransaction(FinancialTransaction transaction) async {
    try {
      _isLoading = true;
      _safeNotify();

      await _financialService.addTransaction(transaction);
      
      // Load data silently to avoid multiple rebuilds
      await loadTransactions(silent: true);
      await loadSummary();

      _isLoading = false;
      _safeNotify();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _safeNotify();
      rethrow;
    }
  }

  // Update transaction
  Future<void> updateTransaction(FinancialTransaction transaction) async {
    try {
      _isLoading = true;
      _safeNotify();

      await _financialService.updateTransaction(transaction);
      
      // Load data silently to avoid multiple rebuilds
      await loadTransactions(silent: true);
      await loadSummary();

      _isLoading = false;
      _safeNotify();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _safeNotify();
      rethrow;
    }
  }

  // Delete transaction
  Future<void> deleteTransaction(String id) async {
    try {
      _isLoading = true;
      _safeNotify();

      await _financialService.deleteTransaction(id);
      
      // Load data silently to avoid multiple rebuilds
      await loadTransactions(silent: true);
      await loadSummary();

      _isLoading = false;
      _safeNotify();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _safeNotify();
      rethrow;
    }
  }

  // Get summary by category
  Future<Map<String, double>> getSummaryByCategory({String? type}) async {
    return await _financialService.getSummaryByCategory(
      type: type,
      startDate: _startDate,
      endDate: _endDate,
    );
  }

  // Get monthly summary
  Future<Map<String, FinancialSummary>> getMonthlySummary(int year) async {
    return await _financialService.getMonthlySummary(year);
  }

  // Initialize - load data on startup (mempertahankan filter tanggal aktif bila ada)
  Future<void> initialize() async {
    try {
      _isLoading = true;
      _error = null;
      _safeNotify();

      // Load both in parallel to avoid blocking
      await Future.wait([
        _financialService
            .getAllTransactions()
            .then((value) => _transactions = value),
        _financialService
            .getSummary(startDate: _startDate, endDate: _endDate)
            .then((value) => _summary = value),
      ]);

      _isLoading = false;
      _safeNotify();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _safeNotify();
    }
  }
}
