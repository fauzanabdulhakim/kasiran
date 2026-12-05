/// Financial Transaction Model
/// Model untuk transaksi keuangan (pemasukan dan pengeluaran)
class FinancialTransaction {
  final String id;
  final String type; // 'income' atau 'expense'
  final String category; // Kategori transaksi
  final double amount;
  final String description;
  final DateTime date;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  FinancialTransaction({
    required this.id,
    required this.type,
    required this.category,
    required this.amount,
    required this.description,
    required this.date,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  // Copy with method
  FinancialTransaction copyWith({
    String? id,
    String? type,
    String? category,
    double? amount,
    String? description,
    DateTime? date,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FinancialTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Convert to Map for database
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'category': category,
      'amount': amount,
      'description': description,
      'date': date.toIso8601String(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  // Create from Map secara defensif agar tahan data null/legacy
  factory FinancialTransaction.fromMap(Map<String, dynamic> map) {
    final now = DateTime.now();
    DateTime parseDate(dynamic raw) {
      if (raw is String && raw.isNotEmpty) {
        return DateTime.tryParse(raw) ?? now;
      }
      return now;
    }

    return FinancialTransaction(
      id: (map['id'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'expense',
      category: (map['category'] as String?) ?? 'other_expense',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      description: (map['description'] as String?) ?? '',
      date: parseDate(map['date']),
      notes: map['notes'] as String?,
      createdAt: parseDate(map['createdAt'] ?? map['created_at']),
      updatedAt: parseDate(map['updatedAt'] ?? map['updated_at']),
    );
  }

  // Check if income
  bool get isIncome => type == 'income';

  // Check if expense
  bool get isExpense => type == 'expense';
}

/// Financial Category Model
/// Model untuk kategori transaksi keuangan
class FinancialCategory {
  final String id;
  final String name;
  final String type; // 'income' atau 'expense'
  final String icon;
  final String color;

  const FinancialCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
  });

  // Predefined income categories
  static const List<FinancialCategory> incomeCategories = [
    FinancialCategory(
      id: 'sales',
      name: 'Penjualan',
      type: 'income',
      icon: '💰',
      color: '4CAF50',
    ),
    FinancialCategory(
      id: 'service',
      name: 'Jasa',
      type: 'income',
      icon: '🛠️',
      color: '2196F3',
    ),
    FinancialCategory(
      id: 'investment',
      name: 'Investasi',
      type: 'income',
      icon: '📈',
      color: '9C27B0',
    ),
    FinancialCategory(
      id: 'other_income',
      name: 'Lainnya',
      type: 'income',
      icon: '➕',
      color: '37474F',
    ),
  ];

  // Predefined expense categories
  static const List<FinancialCategory> expenseCategories = [
    FinancialCategory(
      id: 'purchase',
      name: 'Pembelian Stok',
      type: 'expense',
      icon: '📦',
      color: 'FF9800',
    ),
    FinancialCategory(
      id: 'salary',
      name: 'Gaji Karyawan',
      type: 'expense',
      icon: '👥',
      color: 'F44336',
    ),
    FinancialCategory(
      id: 'rent',
      name: 'Sewa Tempat',
      type: 'expense',
      icon: '🏠',
      color: 'E91E63',
    ),
    FinancialCategory(
      id: 'utilities',
      name: 'Utilitas',
      type: 'expense',
      icon: '💡',
      color: 'FF5722',
    ),
    FinancialCategory(
      id: 'marketing',
      name: 'Marketing',
      type: 'expense',
      icon: '📢',
      color: '673AB7',
    ),
    FinancialCategory(
      id: 'maintenance',
      name: 'Perawatan',
      type: 'expense',
      icon: '🔧',
      color: '607D8B',
    ),
    FinancialCategory(
      id: 'transport',
      name: 'Transport',
      type: 'expense',
      icon: '🚗',
      color: '795548',
    ),
    FinancialCategory(
      id: 'other_expense',
      name: 'Lainnya',
      type: 'expense',
      icon: '➖',
      color: '9E9E9E',
    ),
  ];

  // Get all categories
  static List<FinancialCategory> getAllCategories() {
    return [...incomeCategories, ...expenseCategories];
  }

  // Get categories by type
  static List<FinancialCategory> getCategoriesByType(String type) {
    return type == 'income' ? incomeCategories : expenseCategories;
  }

  // Cari kategori berdasarkan ID tanpa melempar StateError (aman untuk mode debugger)
  static FinancialCategory? getCategoryById(String id) {
    for (final cat in getAllCategories()) {
      if (cat.id == id) return cat;
    }
    return null;
  }
}

/// Financial Summary Model
/// Model untuk summary keuangan
class FinancialSummary {
  final double totalIncome;
  final double totalExpense;
  final double profit;
  final double profitMargin;
  final int transactionCount;

  FinancialSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.profit,
    required this.profitMargin,
    required this.transactionCount,
  });

  bool get isProfitable => profit > 0;
  bool get isLoss => profit < 0;
  bool get isBreakEven => profit == 0;
}
