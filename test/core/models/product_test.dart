import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/models/product.dart';

/// Unit test untuk model Product
void main() {
  group('Product Model Tests', () {
    late Product testProduct;
    late DateTime testDate;

    setUp(() {
      testDate = DateTime(2024, 1, 1, 12, 0, 0);
      testProduct = Product(
        id: 'prod-001',
        name: 'Nasi Goreng',
        code: 'NG001',
        categoryId: 'cat-001',
        categoryName: 'Makanan',
        price: 25000,
        stock: 50,
        discount: 10,
        imagePath: '/path/to/image.png',
        createdAt: testDate,
        updatedAt: testDate,
      );
    });

    group('Constructor Tests', () {
      test('harus membuat Product dengan nilai yang benar', () {
        expect(testProduct.id, 'prod-001');
        expect(testProduct.name, 'Nasi Goreng');
        expect(testProduct.code, 'NG001');
        expect(testProduct.categoryId, 'cat-001');
        expect(testProduct.categoryName, 'Makanan');
        expect(testProduct.price, 25000);
        expect(testProduct.stock, 50);
        expect(testProduct.discount, 10);
        expect(testProduct.imagePath, '/path/to/image.png');
        expect(testProduct.createdAt, testDate);
        expect(testProduct.updatedAt, testDate);
      });

      test('harus membuat Product dengan nilai default discount = 0', () {
        final product = Product(
          id: 'prod-002',
          name: 'Mie Goreng',
          price: 20000,
          stock: 30,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(product.discount, 0);
        expect(product.code, isNull);
        expect(product.categoryId, isNull);
        expect(product.categoryName, isNull);
        expect(product.imagePath, isNull);
      });
    });

    group('fromMap Tests', () {
      test('harus mengkonversi Map ke Product dengan benar', () {
        final map = {
          'id': 'prod-001',
          'name': 'Nasi Goreng',
          'code': 'NG001',
          'category_id': 'cat-001',
          'category_name': 'Makanan',
          'price': 25000,
          'stock': 50,
          'discount': 10,
          'image_path': '/path/to/image.png',
          'created_at': '2024-01-01T12:00:00.000',
          'updated_at': '2024-01-01T12:00:00.000',
        };

        final product = Product.fromMap(map);

        expect(product.id, 'prod-001');
        expect(product.name, 'Nasi Goreng');
        expect(product.code, 'NG001');
        expect(product.categoryId, 'cat-001');
        expect(product.categoryName, 'Makanan');
        expect(product.price, 25000);
        expect(product.stock, 50);
        expect(product.discount, 10);
        expect(product.imagePath, '/path/to/image.png');
      });

      test('harus menangani nilai null dengan benar', () {
        final map = {
          'id': 'prod-001',
          'name': 'Nasi Goreng',
          'code': null,
          'category_id': null,
          'category_name': null,
          'price': 25000,
          'stock': 50,
          'discount': null,
          'image_path': null,
          'created_at': '2024-01-01T12:00:00.000',
          'updated_at': '2024-01-01T12:00:00.000',
        };

        final product = Product.fromMap(map);

        expect(product.code, isNull);
        expect(product.categoryId, isNull);
        expect(product.categoryName, isNull);
        expect(product.discount, 0);
        expect(product.imagePath, isNull);
      });

      test('harus mengkonversi price integer ke double', () {
        final map = {
          'id': 'prod-001',
          'name': 'Nasi Goreng',
          'price': 25000, // integer
          'stock': 50,
          'created_at': '2024-01-01T12:00:00.000',
          'updated_at': '2024-01-01T12:00:00.000',
        };

        final product = Product.fromMap(map);
        expect(product.price, isA<double>());
        expect(product.price, 25000.0);
      });
    });

    group('toMap Tests', () {
      test('harus mengkonversi Product ke Map dengan benar', () {
        final map = testProduct.toMap();

        expect(map['id'], 'prod-001');
        expect(map['name'], 'Nasi Goreng');
        expect(map['code'], 'NG001');
        expect(map['category_id'], 'cat-001');
        expect(map['category_name'], 'Makanan');
        expect(map['price'], 25000);
        expect(map['stock'], 50);
        expect(map['discount'], 10);
        expect(map['image_path'], '/path/to/image.png');
        expect(map['created_at'], testDate.toIso8601String());
        expect(map['updated_at'], testDate.toIso8601String());
      });

      test('roundtrip fromMap -> toMap -> fromMap harus konsisten', () {
        final map1 = testProduct.toMap();
        final product2 = Product.fromMap(map1);
        final map2 = product2.toMap();

        expect(map1['id'], map2['id']);
        expect(map1['name'], map2['name']);
        expect(map1['price'], map2['price']);
        expect(map1['stock'], map2['stock']);
      });
    });

    group('finalPrice Tests', () {
      test('harus menghitung harga final dengan diskon 10%', () {
        expect(testProduct.finalPrice, 22500); // 25000 - 2500 = 22500
      });

      test('harus mengembalikan harga asli jika tidak ada diskon', () {
        final product = Product(
          id: 'prod-001',
          name: 'Test',
          price: 100000,
          stock: 10,
          discount: 0,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(product.finalPrice, 100000);
      });

      test('harus menghitung diskon 50% dengan benar', () {
        final product = Product(
          id: 'prod-001',
          name: 'Test',
          price: 100000,
          stock: 10,
          discount: 50,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(product.finalPrice, 50000);
      });

      test('harus menghitung diskon 100% dengan benar', () {
        final product = Product(
          id: 'prod-001',
          name: 'Test',
          price: 100000,
          stock: 10,
          discount: 100,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(product.finalPrice, 0);
      });
    });

    group('isLowStock Tests', () {
      test('harus mengembalikan true jika stok <= 10', () {
        final lowStockProduct = testProduct.copyWith(stock: 10);
        expect(lowStockProduct.isLowStock, true);
      });

      test('harus mengembalikan true jika stok < 10', () {
        final lowStockProduct = testProduct.copyWith(stock: 5);
        expect(lowStockProduct.isLowStock, true);
      });

      test('harus mengembalikan false jika stok > 10', () {
        expect(testProduct.isLowStock, false); // stock = 50
      });

      test('harus mengembalikan true jika stok = 0', () {
        final zeroStockProduct = testProduct.copyWith(stock: 0);
        expect(zeroStockProduct.isLowStock, true);
      });
    });

    group('copyWith Tests', () {
      test('harus membuat salinan dengan nilai yang diubah', () {
        final updatedProduct = testProduct.copyWith(
          name: 'Mie Goreng',
          price: 18000,
          stock: 25,
        );

        expect(updatedProduct.name, 'Mie Goreng');
        expect(updatedProduct.price, 18000);
        expect(updatedProduct.stock, 25);
        // Nilai yang tidak diubah harus tetap sama
        expect(updatedProduct.id, testProduct.id);
        expect(updatedProduct.code, testProduct.code);
        expect(updatedProduct.categoryId, testProduct.categoryId);
      });

      test('harus membuat salinan identik jika tidak ada perubahan', () {
        final copiedProduct = testProduct.copyWith();

        expect(copiedProduct.id, testProduct.id);
        expect(copiedProduct.name, testProduct.name);
        expect(copiedProduct.price, testProduct.price);
        expect(copiedProduct.stock, testProduct.stock);
      });
    });

    group('Equality Tests', () {
      test('harus equal jika id sama', () {
        final product1 = Product(
          id: 'prod-001',
          name: 'Nasi Goreng',
          price: 25000,
          stock: 50,
          createdAt: testDate,
          updatedAt: testDate,
        );

        final product2 = Product(
          id: 'prod-001',
          name: 'Mie Goreng', // nama berbeda tapi id sama
          price: 18000,
          stock: 30,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(product1 == product2, true);
        expect(product1.hashCode, product2.hashCode);
      });

      test('harus tidak equal jika id berbeda', () {
        final product1 = Product(
          id: 'prod-001',
          name: 'Nasi Goreng',
          price: 25000,
          stock: 50,
          createdAt: testDate,
          updatedAt: testDate,
        );

        final product2 = Product(
          id: 'prod-002',
          name: 'Nasi Goreng',
          price: 25000,
          stock: 50,
          createdAt: testDate,
          updatedAt: testDate,
        );

        expect(product1 == product2, false);
      });
    });

    group('toString Tests', () {
      test('harus mengembalikan string yang benar', () {
        final str = testProduct.toString();
        expect(str.contains('prod-001'), true);
        expect(str.contains('Nasi Goreng'), true);
        expect(str.contains('25000'), true);
        expect(str.contains('50'), true);
      });
    });
  });
}
