import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/models/category.dart';

/// Unit test untuk model Category
void main() {
  group('Category Model Tests', () {
    late Category testCategory;
    late DateTime testDate;

    setUp(() {
      testDate = DateTime(2024, 1, 1, 12, 0, 0);
      testCategory = Category(
        id: 'cat-001',
        name: 'Makanan',
        createdAt: testDate,
      );
    });

    group('Constructor Tests', () {
      test('harus membuat Category dengan nilai yang benar', () {
        expect(testCategory.id, 'cat-001');
        expect(testCategory.name, 'Makanan');
        expect(testCategory.createdAt, testDate);
      });
    });

    group('fromMap Tests', () {
      test('harus mengkonversi Map ke Category dengan benar', () {
        final map = {
          'id': 'cat-001',
          'name': 'Makanan',
          'created_at': '2024-01-01T12:00:00.000',
        };

        final category = Category.fromMap(map);

        expect(category.id, 'cat-001');
        expect(category.name, 'Makanan');
        expect(category.createdAt.year, 2024);
        expect(category.createdAt.month, 1);
        expect(category.createdAt.day, 1);
      });
    });

    group('toMap Tests', () {
      test('harus mengkonversi Category ke Map dengan benar', () {
        final map = testCategory.toMap();

        expect(map['id'], 'cat-001');
        expect(map['name'], 'Makanan');
        expect(map['created_at'], testDate.toIso8601String());
      });

      test('roundtrip fromMap -> toMap -> fromMap harus konsisten', () {
        final map1 = testCategory.toMap();
        final category2 = Category.fromMap(map1);
        final map2 = category2.toMap();

        expect(map1['id'], map2['id']);
        expect(map1['name'], map2['name']);
      });
    });

    group('copyWith Tests', () {
      test('harus membuat salinan dengan nilai yang diubah', () {
        final updatedCategory = testCategory.copyWith(name: 'Minuman');

        expect(updatedCategory.name, 'Minuman');
        expect(updatedCategory.id, testCategory.id);
        expect(updatedCategory.createdAt, testCategory.createdAt);
      });

      test('harus membuat salinan identik jika tidak ada perubahan', () {
        final copiedCategory = testCategory.copyWith();

        expect(copiedCategory.id, testCategory.id);
        expect(copiedCategory.name, testCategory.name);
        expect(copiedCategory.createdAt, testCategory.createdAt);
      });

      test('harus bisa mengubah semua properti', () {
        final newDate = DateTime(2024, 6, 15);
        final updatedCategory = testCategory.copyWith(
          id: 'cat-002',
          name: 'Snack',
          createdAt: newDate,
        );

        expect(updatedCategory.id, 'cat-002');
        expect(updatedCategory.name, 'Snack');
        expect(updatedCategory.createdAt, newDate);
      });
    });

    group('Equality Tests', () {
      test('harus equal jika id sama', () {
        final category1 = Category(
          id: 'cat-001',
          name: 'Makanan',
          createdAt: testDate,
        );

        final category2 = Category(
          id: 'cat-001',
          name: 'Minuman', // nama berbeda tapi id sama
          createdAt: DateTime.now(),
        );

        expect(category1 == category2, true);
        expect(category1.hashCode, category2.hashCode);
      });

      test('harus tidak equal jika id berbeda', () {
        final category1 = Category(
          id: 'cat-001',
          name: 'Makanan',
          createdAt: testDate,
        );

        final category2 = Category(
          id: 'cat-002',
          name: 'Makanan',
          createdAt: testDate,
        );

        expect(category1 == category2, false);
      });

      test('harus tidak equal dengan objek berbeda tipe', () {
        final category = Category(
          id: 'cat-001',
          name: 'Makanan',
          createdAt: testDate,
        );

        // ignore: unrelated_type_equality_checks
        expect(category == 'cat-001', false);
      });
    });

    group('toString Tests', () {
      test('harus mengembalikan string yang benar', () {
        final str = testCategory.toString();
        expect(str.contains('cat-001'), true);
        expect(str.contains('Makanan'), true);
      });
    });

    group('Edge Cases', () {
      test('harus menangani nama kosong', () {
        final category = Category(id: 'cat-001', name: '', createdAt: testDate);

        expect(category.name, '');
      });

      test('harus menangani nama dengan karakter khusus', () {
        final category = Category(
          id: 'cat-001',
          name: 'Makanan & Minuman (Spesial)',
          createdAt: testDate,
        );

        expect(category.name, 'Makanan & Minuman (Spesial)');
      });

      test('harus menangani nama dengan unicode', () {
        final category = Category(
          id: 'cat-001',
          name: '🍔 Fast Food',
          createdAt: testDate,
        );

        expect(category.name, '🍔 Fast Food');
      });
    });
  });
}
