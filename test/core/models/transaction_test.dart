import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/models/transaction.dart';

/// Unit test untuk model Transaction dan TransactionItem
void main() {
  group('Transaction Model Tests', () {
    late Transaction testTransaction;
    late List<TransactionItem> testItems;
    late DateTime testDate;

    setUp(() {
      testDate = DateTime(2024, 1, 1, 12, 0, 0);

      testItems = [
        TransactionItem(
          id: 'item-001',
          transactionId: 'TXN20240101120000',
          productId: 'prod-001',
          productName: 'Nasi Goreng',
          quantity: 2,
          price: 25000,
          discount: 10,
        ),
        TransactionItem(
          id: 'item-002',
          transactionId: 'TXN20240101120000',
          productId: 'prod-002',
          productName: 'Mie Goreng',
          quantity: 1,
          price: 20000,
          discount: 0,
        ),
      ];

      testTransaction = Transaction(
        id: 'uuid-001',
        transactionId: 'TXN20240101120000',
        subtotal: 70000,
        discount: 5000,
        total: 60000,
        paymentAmount: 100000,
        changeAmount: 40000,
        customerId: 'cust-001',
        customerName: 'John Doe',
        timestamp: testDate,
        items: testItems,
      );
    });

    group('Transaction Constructor Tests', () {
      test('harus membuat Transaction dengan nilai yang benar', () {
        expect(testTransaction.id, 'uuid-001');
        expect(testTransaction.transactionId, 'TXN20240101120000');
        expect(testTransaction.subtotal, 70000);
        expect(testTransaction.discount, 5000);
        expect(testTransaction.total, 60000);
        expect(testTransaction.paymentAmount, 100000);
        expect(testTransaction.changeAmount, 40000);
        expect(testTransaction.customerId, 'cust-001');
        expect(testTransaction.customerName, 'John Doe');
        expect(testTransaction.timestamp, testDate);
        expect(testTransaction.items.length, 2);
      });

      test('harus membuat Transaction dengan nilai default', () {
        final transaction = Transaction(
          id: 'uuid-001',
          transactionId: 'TXN001',
          subtotal: 50000,
          total: 50000,
          paymentAmount: 50000,
          changeAmount: 0,
          timestamp: testDate,
        );

        expect(transaction.discount, 0);
        expect(transaction.customerId, isNull);
        expect(transaction.customerName, isNull);
        expect(transaction.items, isEmpty);
      });
    });

    group('Transaction fromMap Tests', () {
      test('harus mengkonversi Map ke Transaction dengan benar', () {
        final map = {
          'id': 'uuid-001',
          'transaction_id': 'TXN20240101120000',
          'subtotal': 70000,
          'discount': 5000,
          'total': 60000,
          'payment_amount': 100000,
          'change_amount': 40000,
          'customer_id': 'cust-001',
          'customer_name': 'John Doe',
          'timestamp': '2024-01-01T12:00:00.000',
        };

        final transaction = Transaction.fromMap(map, items: testItems);

        expect(transaction.id, 'uuid-001');
        expect(transaction.transactionId, 'TXN20240101120000');
        expect(transaction.subtotal, 70000);
        expect(transaction.discount, 5000);
        expect(transaction.total, 60000);
        expect(transaction.paymentAmount, 100000);
        expect(transaction.changeAmount, 40000);
        expect(transaction.customerId, 'cust-001');
        expect(transaction.customerName, 'John Doe');
        expect(transaction.items.length, 2);
      });

      test('harus menangani nilai null dengan benar', () {
        final map = {
          'id': 'uuid-001',
          'transaction_id': 'TXN001',
          'subtotal': 50000,
          'discount': null,
          'total': 50000,
          'payment_amount': 50000,
          'change_amount': 0,
          'customer_id': null,
          'customer_name': null,
          'timestamp': '2024-01-01T12:00:00.000',
        };

        final transaction = Transaction.fromMap(map);

        expect(transaction.discount, 0);
        expect(transaction.customerId, isNull);
        expect(transaction.customerName, isNull);
        expect(transaction.items, isEmpty);
      });
    });

    group('Transaction toMap Tests', () {
      test('harus mengkonversi Transaction ke Map dengan benar', () {
        final map = testTransaction.toMap();

        expect(map['id'], 'uuid-001');
        expect(map['transaction_id'], 'TXN20240101120000');
        expect(map['subtotal'], 70000);
        expect(map['discount'], 5000);
        expect(map['total'], 60000);
        expect(map['payment_amount'], 100000);
        expect(map['change_amount'], 40000);
        expect(map['customer_id'], 'cust-001');
        expect(map['customer_name'], 'John Doe');
        expect(map['timestamp'], testDate.toIso8601String());
      });
    });

    group('Transaction copyWith Tests', () {
      test('harus membuat salinan dengan nilai yang diubah', () {
        final updatedTransaction = testTransaction.copyWith(
          total: 55000,
          paymentAmount: 60000,
          changeAmount: 5000,
        );

        expect(updatedTransaction.total, 55000);
        expect(updatedTransaction.paymentAmount, 60000);
        expect(updatedTransaction.changeAmount, 5000);
        // Nilai yang tidak diubah harus tetap sama
        expect(updatedTransaction.id, testTransaction.id);
        expect(updatedTransaction.transactionId, testTransaction.transactionId);
        expect(updatedTransaction.customerId, testTransaction.customerId);
      });
    });

    group('Transaction toString Tests', () {
      test('harus mengembalikan string yang benar', () {
        final str = testTransaction.toString();
        expect(str.contains('TXN20240101120000'), true);
        expect(str.contains('60000'), true);
      });
    });
  });

  group('TransactionItem Model Tests', () {
    late TransactionItem testItem;

    setUp(() {
      testItem = TransactionItem(
        id: 'item-001',
        transactionId: 'TXN20240101120000',
        productId: 'prod-001',
        productName: 'Nasi Goreng',
        quantity: 2,
        price: 25000,
        discount: 10,
      );
    });

    group('TransactionItem Constructor Tests', () {
      test('harus membuat TransactionItem dengan nilai yang benar', () {
        expect(testItem.id, 'item-001');
        expect(testItem.transactionId, 'TXN20240101120000');
        expect(testItem.productId, 'prod-001');
        expect(testItem.productName, 'Nasi Goreng');
        expect(testItem.quantity, 2);
        expect(testItem.price, 25000);
        expect(testItem.discount, 10);
      });

      test('harus membuat TransactionItem dengan default discount = 0', () {
        final item = TransactionItem(
          id: 'item-001',
          transactionId: 'TXN001',
          productId: 'prod-001',
          productName: 'Test Product',
          quantity: 1,
          price: 10000,
        );

        expect(item.discount, 0);
      });
    });

    group('TransactionItem fromMap Tests', () {
      test('harus mengkonversi Map ke TransactionItem dengan benar', () {
        final map = {
          'id': 'item-001',
          'transaction_id': 'TXN20240101120000',
          'product_id': 'prod-001',
          'product_name': 'Nasi Goreng',
          'quantity': 2,
          'price': 25000,
          'discount': 10,
        };

        final item = TransactionItem.fromMap(map);

        expect(item.id, 'item-001');
        expect(item.transactionId, 'TXN20240101120000');
        expect(item.productId, 'prod-001');
        expect(item.productName, 'Nasi Goreng');
        expect(item.quantity, 2);
        expect(item.price, 25000);
        expect(item.discount, 10);
      });
    });

    group('TransactionItem toMap Tests', () {
      test('harus mengkonversi TransactionItem ke Map dengan benar', () {
        final map = testItem.toMap();

        expect(map['id'], 'item-001');
        expect(map['transaction_id'], 'TXN20240101120000');
        expect(map['product_id'], 'prod-001');
        expect(map['product_name'], 'Nasi Goreng');
        expect(map['quantity'], 2);
        expect(map['price'], 25000);
        expect(map['discount'], 10);
      });
    });

    group('TransactionItem lineTotal Tests', () {
      test('harus menghitung lineTotal dengan diskon', () {
        // price = 25000, discount = 10%, quantity = 2
        // priceAfterDiscount = 25000 - (25000 * 10 / 100) = 22500
        // lineTotal = 22500 * 2 = 45000
        expect(testItem.lineTotal, 45000);
      });

      test('harus menghitung lineTotal tanpa diskon', () {
        final item = TransactionItem(
          id: 'item-001',
          transactionId: 'TXN001',
          productId: 'prod-001',
          productName: 'Test',
          quantity: 3,
          price: 10000,
          discount: 0,
        );

        // lineTotal = 10000 * 3 = 30000
        expect(item.lineTotal, 30000);
      });

      test('harus menghitung lineTotal dengan diskon 50%', () {
        final item = TransactionItem(
          id: 'item-001',
          transactionId: 'TXN001',
          productId: 'prod-001',
          productName: 'Test',
          quantity: 4,
          price: 20000,
          discount: 50,
        );

        // priceAfterDiscount = 20000 - (20000 * 50 / 100) = 10000
        // lineTotal = 10000 * 4 = 40000
        expect(item.lineTotal, 40000);
      });
    });

    group('TransactionItem copyWith Tests', () {
      test('harus membuat salinan dengan nilai yang diubah', () {
        final updatedItem = testItem.copyWith(quantity: 5, price: 20000);

        expect(updatedItem.quantity, 5);
        expect(updatedItem.price, 20000);
        expect(updatedItem.id, testItem.id);
        expect(updatedItem.productName, testItem.productName);
      });
    });

    group('TransactionItem toString Tests', () {
      test('harus mengembalikan string yang benar', () {
        final str = testItem.toString();
        expect(str.contains('Nasi Goreng'), true);
        expect(str.contains('2'), true);
        expect(str.contains('25000'), true);
      });
    });
  });
}
