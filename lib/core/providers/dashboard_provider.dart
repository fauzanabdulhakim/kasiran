import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';
import '../models/product.dart';
import '../models/transaction.dart';
import '../services/product_service.dart';
import '../services/transaction_service.dart';

/// Provider MVVM terpusat untuk layar Dashboard
/// Menggunakan query paralel Future.wait tanpa query harian duplikat
class DashboardProvider with ChangeNotifier {
  final TransactionService _transactionService;
  final ProductService _productService;

  DashboardProvider({
    TransactionService? transactionService,
    ProductService? productService,
  })  : _transactionService = transactionService ?? TransactionService(),
        _productService = productService ?? ProductService();

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;
  double _todaySales = 0;
  int _todayTransactions = 0;
  List<Product> _lowStockProducts = [];
  List<Transaction> _recentTransactions = [];

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get error => _error;
  double get todaySales => _todaySales;
  int get todayTransactions => _todayTransactions;
  List<Product> get lowStockProducts => _lowStockProducts;
  List<Transaction> get recentTransactions => _recentTransactions;

  Future<void> loadDashboardData({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // Eksekusi 3 query independen secara paralel (tidak ada lagi query harian duplikat)
      final results = await Future.wait([
        _transactionService.getSalesSummary(startDate: today, endDate: today),
        _productService.getLowStockProducts(
          threshold: AppConstants.lowStockThreshold,
        ),
        _transactionService.getAllTransactions(limit: 5),
      ]);

      final summary = results[0] as Map<String, dynamic>;
      _todaySales = (summary['totalSales'] as num?)?.toDouble() ?? 0.0;
      _todayTransactions = (summary['transactionCount'] as num?)?.toInt() ?? 0;
      _lowStockProducts = results[1] as List<Product>;
      _recentTransactions = results[2] as List<Transaction>;
      _hasLoaded = true;
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
