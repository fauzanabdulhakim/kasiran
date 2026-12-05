import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/models/customer.dart';

/// Unit test untuk model Customer
void main() {
  group('Customer Model Tests', () {
    late Customer testCustomer;
    late DateTime testDate;

    setUp(() {
      testDate = DateTime(2024, 1, 1, 12, 0, 0);
      testCustomer = Customer(
        id: 'cust-001',
        name: 'John Doe',
        phone: '081234567890',
        email: 'john@example.com',
        totalTransactions: 10,
        totalSpent: 1000000,
        createdAt: testDate,
        updatedAt: testDate,
      );
    });

    group('Constructor Tests', () {
      test('harus membuat Customer dengan nilai yang benar', () {
        expect(testCustomer.id, 'cust-001');
        expect(testCustomer.name, 'John Doe');
        expect(testCustomer.phone, '081234567890');
        expect(testCustomer.email, 'john@example.com');
        expect(testCustomer.totalTransactions, 10);
        expect(testCustomer.totalSpent, 1000000);
        expect(testCustomer.createdAt, testDate);
        expect(testCustomer.updatedAt, testDate);
      });

      test('harus membuat Customer dengan nilai default', () {
        final customer = Customer(
          id: 'cust-001',
          name: 'Jane Doe',
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(customer.phone, isNull);
        expect(customer.email, isNull);
        expect(customer.totalTransactions, 0);
        expect(customer.totalSpent, 0);
      });
    });

    group('fromMap Tests', () {
      test('harus mengkonversi Map ke Customer dengan benar', () {
        final map = {
          'id': 'cust-001',
          'name': 'John Doe',
          'phone': '081234567890',
          'email': 'john@example.com',
          'total_transactions': 10,
          'total_spent': 1000000,
          'created_at': '2024-01-01T12:00:00.000',
          'updated_at': '2024-01-01T12:00:00.000',
        };

        final customer = Customer.fromMap(map);

        expect(customer.id, 'cust-001');
        expect(customer.name, 'John Doe');
        expect(customer.phone, '081234567890');
        expect(customer.email, 'john@example.com');
        expect(customer.totalTransactions, 10);
        expect(customer.totalSpent, 1000000);
      });

      test('harus menangani nilai null dengan benar', () {
        final map = {
          'id': 'cust-001',
          'name': 'John Doe',
          'phone': null,
          'email': null,
          'total_transactions': null,
          'total_spent': null,
          'created_at': '2024-01-01T12:00:00.000',
          'updated_at': '2024-01-01T12:00:00.000',
        };

        final customer = Customer.fromMap(map);

        expect(customer.phone, isNull);
        expect(customer.email, isNull);
        expect(customer.totalTransactions, 0);
        expect(customer.totalSpent, 0);
      });

      test('harus mengkonversi total_spent integer ke double', () {
        final map = {
          'id': 'cust-001',
          'name': 'John Doe',
          'total_transactions': 5,
          'total_spent': 500000, // integer
          'created_at': '2024-01-01T12:00:00.000',
          'updated_at': '2024-01-01T12:00:00.000',
        };

        final customer = Customer.fromMap(map);
        expect(customer.totalSpent, isA<double>());
        expect(customer.totalSpent, 500000.0);
      });
    });

    group('toMap Tests', () {
      test('harus mengkonversi Customer ke Map dengan benar', () {
        final map = testCustomer.toMap();

        expect(map['id'], 'cust-001');
        expect(map['name'], 'John Doe');
        expect(map['phone'], '081234567890');
        expect(map['email'], 'john@example.com');
        expect(map['total_transactions'], 10);
        expect(map['total_spent'], 1000000);
        expect(map['created_at'], testDate.toIso8601String());
        expect(map['updated_at'], testDate.toIso8601String());
      });

      test('roundtrip fromMap -> toMap -> fromMap harus konsisten', () {
        final map1 = testCustomer.toMap();
        final customer2 = Customer.fromMap(map1);
        final map2 = customer2.toMap();

        expect(map1['id'], map2['id']);
        expect(map1['name'], map2['name']);
        expect(map1['phone'], map2['phone']);
        expect(map1['email'], map2['email']);
      });
    });

    group('averageSpent Tests', () {
      test('harus menghitung rata-rata spending dengan benar', () {
        // totalSpent = 1000000, totalTransactions = 10
        // averageSpent = 1000000 / 10 = 100000
        expect(testCustomer.averageSpent, 100000);
      });

      test('harus mengembalikan 0 jika tidak ada transaksi', () {
        final customer = Customer(
          id: 'cust-001',
          name: 'New Customer',
          totalTransactions: 0,
          totalSpent: 0,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(customer.averageSpent, 0);
      });

      test('harus menghitung dengan benar untuk satu transaksi', () {
        final customer = Customer(
          id: 'cust-001',
          name: 'New Customer',
          totalTransactions: 1,
          totalSpent: 150000,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(customer.averageSpent, 150000);
      });

      test('harus menghitung dengan benar untuk angka desimal', () {
        final customer = Customer(
          id: 'cust-001',
          name: 'Customer',
          totalTransactions: 3,
          totalSpent: 100000,
          createdAt: testDate,
          updatedAt: testDate,
        );

        // 100000 / 3 = 33333.333...
        expect(customer.averageSpent, closeTo(33333.33, 0.01));
      });
    });

    group('copyWith Tests', () {
      test('harus membuat salinan dengan nilai yang diubah', () {
        final updatedCustomer = testCustomer.copyWith(
          name: 'Jane Doe',
          phone: '089876543210',
          totalTransactions: 15,
        );

        expect(updatedCustomer.name, 'Jane Doe');
        expect(updatedCustomer.phone, '089876543210');
        expect(updatedCustomer.totalTransactions, 15);
        // Nilai yang tidak diubah harus tetap sama
        expect(updatedCustomer.id, testCustomer.id);
        expect(updatedCustomer.email, testCustomer.email);
        expect(updatedCustomer.totalSpent, testCustomer.totalSpent);
      });

      test('harus membuat salinan identik jika tidak ada perubahan', () {
        final copiedCustomer = testCustomer.copyWith();

        expect(copiedCustomer.id, testCustomer.id);
        expect(copiedCustomer.name, testCustomer.name);
        expect(copiedCustomer.phone, testCustomer.phone);
      });
    });

    group('Equality Tests', () {
      test('harus equal jika id sama', () {
        final customer1 = Customer(
          id: 'cust-001',
          name: 'John Doe',
          createdAt: testDate,
          updatedAt: testDate,
        );

        final customer2 = Customer(
          id: 'cust-001',
          name: 'Jane Doe', // nama berbeda tapi id sama
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        expect(customer1 == customer2, true);
        expect(customer1.hashCode, customer2.hashCode);
      });

      test('harus tidak equal jika id berbeda', () {
        final customer1 = Customer(
          id: 'cust-001',
          name: 'John Doe',
          createdAt: testDate,
          updatedAt: testDate,
        );

        final customer2 = Customer(
          id: 'cust-002',
          name: 'John Doe',
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(customer1 == customer2, false);
      });
    });

    group('toString Tests', () {
      test('harus mengembalikan string yang benar', () {
        final str = testCustomer.toString();
        expect(str.contains('cust-001'), true);
        expect(str.contains('John Doe'), true);
        expect(str.contains('081234567890'), true);
      });
    });

    group('Phone Validation Edge Cases', () {
      test('harus menangani nomor telepon dengan format berbeda', () {
        final customer1 = Customer(
          id: 'cust-001',
          name: 'Test',
          phone: '+6281234567890',
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(customer1.phone, '+6281234567890');

        final customer2 = Customer(
          id: 'cust-002',
          name: 'Test',
          phone: '0812-3456-7890',
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(customer2.phone, '0812-3456-7890');
      });
    });

    group('Email Edge Cases', () {
      test('harus menangani email dengan format berbeda', () {
        final customer = Customer(
          id: 'cust-001',
          name: 'Test',
          email: 'user.name+tag@subdomain.example.com',
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(customer.email, 'user.name+tag@subdomain.example.com');
      });
    });
  });
}
