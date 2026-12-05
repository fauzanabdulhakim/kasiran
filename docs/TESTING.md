# Dokumentasi Unit Test - Kasiran POS

## Ringkasan

Aplikasi Kasiran POS memiliki **227 test cases** yang mencakup berbagai aspek aplikasi.

## Struktur Test

```
test/
├── widget_test.dart                     # Test dasar aplikasi
├── all_tests.dart                       # Dokumentasi struktur test
│
├── core/
│   ├── models/
│   │   ├── product_test.dart            # 32 tests - Model Product
│   │   ├── transaction_test.dart        # 27 tests - Model Transaction & TransactionItem
│   │   ├── category_test.dart           # 20 tests - Model Category
│   │   ├── customer_test.dart           # 24 tests - Model Customer
│   │   ├── settings_test.dart           # 26 tests - Model Settings
│   │   └── financial_transaction_test.dart  # 23 tests - Model FinancialTransaction
│   │
│   ├── services/
│   │   └── security_service_test.dart   # 12 tests - SecurityService
│   │
│   └── utils/
│       └── text_formatter_test.dart     # 26 tests - TextFormatter utility
│
└── widgets/
    ├── basic_widget_test.dart           # 15 tests - Widget dasar
    ├── product_widget_test.dart         # 10 tests - Widget produk
    ├── transaction_widget_test.dart     # 12 tests - Widget transaksi
    ├── menu_widget_test.dart            # 12 tests - Widget menu & navigasi
    ├── input_widget_test.dart           # 14 tests - Widget form & input
    └── ux_elements_test.dart            # 16 tests - UX Elements
```

## Cara Menjalankan Test

### Menjalankan Semua Test
```bash
flutter test
```

### Menjalankan Test Tertentu
```bash
# Test model saja
flutter test test/core/models/

# Test services saja
flutter test test/core/services/

# Test utils saja
flutter test test/core/utils/

# Test widgets saja
flutter test test/widgets/

# Test spesifik file
flutter test test/core/models/product_test.dart
```

### Menjalankan dengan Coverage
```bash
flutter test --coverage
```

### Menjalankan dengan Verbose Output
```bash
flutter test --reporter=expanded
```

## Kategori Test

### 1. Model Tests
Test untuk memastikan model data berfungsi dengan benar:
- Constructor dan nilai default
- Konversi `fromMap` dan `toMap`
- Method `copyWith`
- Computed properties (seperti `finalPrice`, `isLowStock`)
- Equality dan hashCode
- Edge cases

### 2. Service Tests
Test untuk memastikan business logic berfungsi:
- Validasi format PIN
- Edge cases untuk input tidak valid

### 3. Utility Tests
Test untuk helper functions:
- `capitalizeWords` - Kapitalisasi setiap kata
- `capitalizeSentence` - Kapitalisasi huruf pertama
- Edge cases (string kosong, unicode, dll)

### 4. Widget Tests
Test untuk UI components:
- **Basic Widgets**: MaterialApp, Button, TextField, ListView
- **Product Widgets**: Product card, list, search, grid view
- **Transaction Widgets**: Cart, payment input, transaction history
- **Menu Widgets**: Bottom navigation, drawer, tab bar, popup menu
- **Input Widgets**: Dropdown, switch, checkbox, slider, form validation
- **UX Elements**: Loading states, empty states, error handling, feedback

## Fitur yang Ditest

### UI & UX
- [x] Tampilan produk (card, list, grid)
- [x] Tampilan transaksi (cart, pembayaran)
- [x] Navigasi (bottom nav, drawer, tabs)
- [x] Form input dan validasi
- [x] Loading, empty, dan error states
- [x] Dialogs dan snackbars
- [x] Responsive layout

### Model & Data
- [x] Product model
- [x] Transaction model
- [x] Category model
- [x] Customer model
- [x] Settings model
- [x] FinancialTransaction model

### Service & Logic
- [x] PIN validation
- [x] Text formatting

## Catatan Penting

1. **int.tryParse Behavior**: Fungsi `int.tryParse` di Dart secara otomatis trim whitespace di awal dan akhir string. Ini perlu dipertimbangkan saat validasi input.

2. **Test Coverage**: Test saat ini fokus pada unit test dan widget test. Integration test dan end-to-end test bisa ditambahkan di masa depan.

3. **Mocking**: Untuk service yang memerlukan database atau SharedPreferences, gunakan mocking. Dependency `mockito` sudah ditambahkan.

## Menambah Test Baru

Untuk menambah test baru, ikuti pattern yang sudah ada:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/...';

void main() {
  group('NamaGroup Tests', () {
    setUp(() {
      // Setup sebelum setiap test
    });

    test('deskripsi test', () {
      // Arrange
      // Act
      // Assert
      expect(actual, expected);
    });

    testWidgets('deskripsi widget test', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(...));
      expect(find.text('...'), findsOneWidget);
    });
  });
}
```

## Dependencies untuk Testing

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  mockito: ^5.4.4
  build_runner: ^2.4.8
  sqflite_common_ffi: ^2.3.3
```
