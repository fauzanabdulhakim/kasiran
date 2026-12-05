import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/transaction.dart';
import '../services/transaction_service.dart';

/// Provider MVVM terpusat untuk layar Laporan Penjualan
/// Menyediakan debounce pencarian & sinkronisasi penuh antara ringkasan dan filter pelanggan
class ReportProvider with ChangeNotifier {
  final TransactionService _transactionService;

  ReportProvider({TransactionService? transactionService})
      : _transactionService = transactionService ?? TransactionService();

  bool _isLoading = false;
  String? _error;
  String _selectedPeriod = 'today'; // today, week, month, custom
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _customerQuery = '';

  List<Transaction> _transactions = [];
  Map<String, dynamic> _summary = const {
    'transactionCount': 0,
    'totalSales': 0.0,
    'totalDiscount': 0.0,
    'averageTransaction': 0.0,
  };

  Timer? _debounceTimer;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get selectedPeriod => _selectedPeriod;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  String get customerQuery => _customerQuery;
  List<Transaction> get transactions => _transactions;
  Map<String, dynamic> get summary => _summary;

  void setPeriod(String period, {DateTime? customStart, DateTime? customEnd}) {
    _selectedPeriod = period;
    final now = DateTime.now();
    switch (period) {
      case 'today':
        _startDate = DateTime(now.year, now.month, now.day);
        _endDate = DateTime(now.year, now.month, now.day);
        break;
      case 'week':
        _startDate = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 6));
        _endDate = DateTime(now.year, now.month, now.day);
        break;
      case 'month':
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month, now.day);
        break;
      case 'custom':
        if (customStart != null && customEnd != null) {
          _startDate = DateTime(
            customStart.year,
            customStart.month,
            customStart.day,
          );
          _endDate = DateTime(customEnd.year, customEnd.month, customEnd.day);
        }
        break;
    }
    loadReport();
  }

  /// Pencarian nama pelanggan dengan debounce 300ms agar tidak membanjiri SQLite per ketikan
  void setCustomerQueryDebounced(String query) {
    _customerQuery = query;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      loadReport(silent: true);
    });
  }

  Future<void> loadReport({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final trimmedQuery =
          _customerQuery.trim().isEmpty ? null : _customerQuery.trim();
      final results = await Future.wait([
        _transactionService.getAllTransactions(
          startDate: _startDate,
          endDate: _endDate,
          customerNameQuery: trimmedQuery,
        ),
        _transactionService.getSalesSummary(
          startDate: _startDate,
          endDate: _endDate,
          customerNameQuery: trimmedQuery,
        ),
      ]);

      _transactions = results[0] as List<Transaction>;
      _summary = results[1] as Map<String, dynamic>;
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
