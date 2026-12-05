import 'package:flutter/foundation.dart';
import '../models/customer.dart';
import '../services/customer_service.dart';
import '../services/transaction_service.dart';

/// Provider MVVM terpusat untuk manajemen Member / Pelanggan
class CustomerProvider with ChangeNotifier {
  final CustomerService _customerService;
  final TransactionService _transactionService;

  CustomerProvider({
    CustomerService? customerService,
    TransactionService? transactionService,
  })  : _customerService = customerService ?? CustomerService(),
        _transactionService = transactionService ?? TransactionService();

  bool _isLoading = false;
  String? _error;
  List<Customer> _customers = [];
  Map<String, Map<String, dynamic>> _periodStats = {};
  String? _lastSearchQuery;
  DateTime? _lastStartDate;
  DateTime? _lastEndDate;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Customer> get customers => _customers;
  Map<String, Map<String, dynamic>> get periodStats => _periodStats;

  Future<void> loadCustomers({
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
    bool silent = false,
  }) async {
    _lastSearchQuery = searchQuery;
    _lastStartDate = startDate;
    _lastEndDate = endDate;

    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final listFuture = _customerService.getAllCustomers(
        searchQuery: searchQuery,
      );
      if (startDate != null && endDate != null) {
        final results = await Future.wait([
          listFuture,
          _transactionService.getCustomerStatsByPeriod(
            startDate: startDate,
            endDate: endDate,
          ),
        ]);
        _customers = results[0] as List<Customer>;
        _periodStats = results[1] as Map<String, Map<String, dynamic>>;
      } else {
        _customers = await listFuture;
        _periodStats = {};
      }
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadWithLastFilter() {
    return loadCustomers(
      searchQuery: _lastSearchQuery,
      startDate: _lastStartDate,
      endDate: _lastEndDate,
      silent: true,
    );
  }

  Future<void> createCustomer({
    required String name,
    String? phone,
    String discountType = Customer.discountTypePercent,
    double discountValue = 0,
  }) async {
    await _customerService.createCustomer(
      name: name,
      phone: phone,
      discountType: discountType,
      discountValue: discountValue,
    );
    await _reloadWithLastFilter();
  }

  Future<void> updateCustomer(Customer customer) async {
    await _customerService.updateCustomer(customer);
    await _reloadWithLastFilter();
  }

  Future<void> deleteCustomer(String id) async {
    await _customerService.deleteCustomer(id);
    await _reloadWithLastFilter();
  }
}
