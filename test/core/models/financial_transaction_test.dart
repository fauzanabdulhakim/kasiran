import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/models/financial_transaction.dart';

/// Unit test untuk model FinancialTransaction, FinancialCategory, dan FinancialSummary
void main() {
  group('FinancialTransaction Model Tests', () {
    late FinancialTransaction testTransaction;
    late DateTime testDate;

    setUp(() {
      testDate = DateTime(2024, 1, 1, 12, 0, 0);
      testTransaction = FinancialTransaction(
        id: 'fin-001',
        type: 'income',
        category: 'sales',
        amount: 500000,
        description: 'Penjualan harian',
        date: testDate,
        notes: 'Penjualan produk A dan B',
        createdAt: testDate,
        updatedAt: testDate,
      );
    });

    group('Constructor Tests', () {
      test('harus membuat FinancialTransaction dengan nilai yang benar', () {
        expect(testTransaction.id, 'fin-001');
        expect(testTransaction.type, 'income');
        expect(testTransaction.category, 'sales');
        expect(testTransaction.amount, 500000);
        expect(testTransaction.description, 'Penjualan harian');
        expect(testTransaction.date, testDate);
        expect(testTransaction.notes, 'Penjualan produk A dan B');
        expect(testTransaction.createdAt, testDate);
        expect(testTransaction.updatedAt, testDate);
      });

      test('harus membuat FinancialTransaction tanpa notes', () {
        final transaction = FinancialTransaction(
          id: 'fin-002',
          type: 'expense',
          category: 'purchase',
          amount: 200000,
          description: 'Pembelian stok',
          date: testDate,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(transaction.notes, isNull);
      });
    });

    group('fromMap Tests', () {
      test('harus mengkonversi Map ke FinancialTransaction dengan benar', () {
        final map = {
          'id': 'fin-001',
          'type': 'income',
          'category': 'sales',
          'amount': 500000,
          'description': 'Penjualan harian',
          'date': '2024-01-01T12:00:00.000',
          'notes': 'Penjualan produk A dan B',
          'createdAt': '2024-01-01T12:00:00.000',
          'updatedAt': '2024-01-01T12:00:00.000',
        };

        final transaction = FinancialTransaction.fromMap(map);

        expect(transaction.id, 'fin-001');
        expect(transaction.type, 'income');
        expect(transaction.category, 'sales');
        expect(transaction.amount, 500000);
        expect(transaction.description, 'Penjualan harian');
        expect(transaction.notes, 'Penjualan produk A dan B');
      });

      test('harus menangani notes null', () {
        final map = {
          'id': 'fin-001',
          'type': 'expense',
          'category': 'purchase',
          'amount': 100000,
          'description': 'Test',
          'date': '2024-01-01T12:00:00.000',
          'notes': null,
          'createdAt': '2024-01-01T12:00:00.000',
          'updatedAt': '2024-01-01T12:00:00.000',
        };

        final transaction = FinancialTransaction.fromMap(map);

        expect(transaction.notes, isNull);
      });

      test('harus mengkonversi amount integer ke double', () {
        final map = {
          'id': 'fin-001',
          'type': 'income',
          'category': 'sales',
          'amount': 500000, // integer
          'description': 'Test',
          'date': '2024-01-01T12:00:00.000',
          'createdAt': '2024-01-01T12:00:00.000',
          'updatedAt': '2024-01-01T12:00:00.000',
        };

        final transaction = FinancialTransaction.fromMap(map);
        expect(transaction.amount, isA<double>());
        expect(transaction.amount, 500000.0);
      });
    });

    group('toMap Tests', () {
      test('harus mengkonversi FinancialTransaction ke Map dengan benar', () {
        final map = testTransaction.toMap();

        expect(map['id'], 'fin-001');
        expect(map['type'], 'income');
        expect(map['category'], 'sales');
        expect(map['amount'], 500000);
        expect(map['description'], 'Penjualan harian');
        expect(map['date'], testDate.toIso8601String());
        expect(map['notes'], 'Penjualan produk A dan B');
        expect(map['createdAt'], testDate.toIso8601String());
        expect(map['updatedAt'], testDate.toIso8601String());
      });
    });

    group('isIncome and isExpense Tests', () {
      test('isIncome harus true untuk transaksi income', () {
        expect(testTransaction.isIncome, true);
        expect(testTransaction.isExpense, false);
      });

      test('isExpense harus true untuk transaksi expense', () {
        final expenseTransaction = FinancialTransaction(
          id: 'fin-002',
          type: 'expense',
          category: 'purchase',
          amount: 200000,
          description: 'Pembelian',
          date: testDate,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(expenseTransaction.isIncome, false);
        expect(expenseTransaction.isExpense, true);
      });
    });

    group('copyWith Tests', () {
      test('harus membuat salinan dengan nilai yang diubah', () {
        final updatedTransaction = testTransaction.copyWith(
          amount: 750000,
          description: 'Penjualan besar',
        );

        expect(updatedTransaction.amount, 750000);
        expect(updatedTransaction.description, 'Penjualan besar');
        // Nilai yang tidak diubah harus tetap sama
        expect(updatedTransaction.id, testTransaction.id);
        expect(updatedTransaction.type, testTransaction.type);
        expect(updatedTransaction.category, testTransaction.category);
      });
    });
  });

  group('FinancialCategory Model Tests', () {
    group('Predefined Categories Tests', () {
      test('harus memiliki kategori income yang benar', () {
        final incomeCategories = FinancialCategory.incomeCategories;

        expect(incomeCategories.length, 4);
        expect(
          incomeCategories.map((c) => c.id).toList(),
          containsAll(['sales', 'service', 'investment', 'other_income']),
        );
      });

      test('harus memiliki kategori expense yang benar', () {
        final expenseCategories = FinancialCategory.expenseCategories;

        expect(expenseCategories.length, 8);
        expect(
          expenseCategories.map((c) => c.id).toList(),
          containsAll([
            'purchase',
            'salary',
            'rent',
            'utilities',
            'marketing',
            'maintenance',
            'transport',
            'other_expense',
          ]),
        );
      });

      test('semua kategori income harus bertipe income', () {
        for (final category in FinancialCategory.incomeCategories) {
          expect(category.type, 'income');
        }
      });

      test('semua kategori expense harus bertipe expense', () {
        for (final category in FinancialCategory.expenseCategories) {
          expect(category.type, 'expense');
        }
      });
    });

    group('getAllCategories Tests', () {
      test('harus mengembalikan semua kategori', () {
        final allCategories = FinancialCategory.getAllCategories();

        expect(allCategories.length, 12); // 4 income + 8 expense
      });
    });

    group('getCategoriesByType Tests', () {
      test('harus mengembalikan kategori income saja', () {
        final categories = FinancialCategory.getCategoriesByType('income');

        expect(categories.length, 4);
        for (final category in categories) {
          expect(category.type, 'income');
        }
      });

      test('harus mengembalikan kategori expense saja', () {
        final categories = FinancialCategory.getCategoriesByType('expense');

        expect(categories.length, 8);
        for (final category in categories) {
          expect(category.type, 'expense');
        }
      });
    });

    group('getCategoryById Tests', () {
      test('harus mengembalikan kategori yang benar', () {
        final salesCategory = FinancialCategory.getCategoryById('sales');

        expect(salesCategory, isNotNull);
        expect(salesCategory!.name, 'Penjualan');
        expect(salesCategory.type, 'income');
      });

      test('harus mengembalikan null untuk id yang tidak ada', () {
        final category = FinancialCategory.getCategoryById('invalid_id');

        expect(category, isNull);
      });

      test('harus menemukan kategori expense', () {
        final purchaseCategory = FinancialCategory.getCategoryById('purchase');

        expect(purchaseCategory, isNotNull);
        expect(purchaseCategory!.name, 'Pembelian Stok');
        expect(purchaseCategory.type, 'expense');
      });
    });

    group('Category Properties Tests', () {
      test('setiap kategori harus memiliki icon', () {
        for (final category in FinancialCategory.getAllCategories()) {
          expect(category.icon.isNotEmpty, true);
        }
      });

      test('setiap kategori harus memiliki color', () {
        for (final category in FinancialCategory.getAllCategories()) {
          expect(category.color.isNotEmpty, true);
          // Color harus berupa hex string 6 karakter
          expect(category.color.length, 6);
        }
      });
    });
  });

  group('FinancialSummary Model Tests', () {
    group('Constructor Tests', () {
      test('harus membuat FinancialSummary dengan nilai yang benar', () {
        final summary = FinancialSummary(
          totalIncome: 1000000,
          totalExpense: 600000,
          profit: 400000,
          profitMargin: 40.0,
          transactionCount: 25,
        );

        expect(summary.totalIncome, 1000000);
        expect(summary.totalExpense, 600000);
        expect(summary.profit, 400000);
        expect(summary.profitMargin, 40.0);
        expect(summary.transactionCount, 25);
      });
    });

    group('isProfitable, isLoss, isBreakEven Tests', () {
      test('isProfitable harus true jika profit > 0', () {
        final summary = FinancialSummary(
          totalIncome: 1000000,
          totalExpense: 600000,
          profit: 400000,
          profitMargin: 40.0,
          transactionCount: 25,
        );

        expect(summary.isProfitable, true);
        expect(summary.isLoss, false);
        expect(summary.isBreakEven, false);
      });

      test('isLoss harus true jika profit < 0', () {
        final summary = FinancialSummary(
          totalIncome: 500000,
          totalExpense: 700000,
          profit: -200000,
          profitMargin: -40.0,
          transactionCount: 20,
        );

        expect(summary.isProfitable, false);
        expect(summary.isLoss, true);
        expect(summary.isBreakEven, false);
      });

      test('isBreakEven harus true jika profit = 0', () {
        final summary = FinancialSummary(
          totalIncome: 500000,
          totalExpense: 500000,
          profit: 0,
          profitMargin: 0,
          transactionCount: 15,
        );

        expect(summary.isProfitable, false);
        expect(summary.isLoss, false);
        expect(summary.isBreakEven, true);
      });
    });

    group('Edge Cases', () {
      test('harus menangani nilai nol', () {
        final summary = FinancialSummary(
          totalIncome: 0,
          totalExpense: 0,
          profit: 0,
          profitMargin: 0,
          transactionCount: 0,
        );

        expect(summary.isBreakEven, true);
        expect(summary.transactionCount, 0);
      });

      test('harus menangani nilai desimal', () {
        final summary = FinancialSummary(
          totalIncome: 1000000.50,
          totalExpense: 600000.25,
          profit: 400000.25,
          profitMargin: 40.0025,
          transactionCount: 25,
        );

        expect(summary.totalIncome, 1000000.50);
        expect(summary.profit, 400000.25);
        expect(summary.profitMargin, closeTo(40.0025, 0.0001));
      });
    });
  });
}
