/// Dokumentasi struktur unit test aplikasi Kasiran POS
library;

// Ini adalah file dokumentasi untuk struktur test.
// Jalankan test menggunakan perintah: flutter test

/// CARA MENJALANKAN TEST:
/// 
/// Jalankan semua test:
///   flutter test
/// 
/// Jalankan test tertentu:
///   flutter test test/core/models/
///   flutter test test/core/services/
///   flutter test test/core/utils/
///   flutter test test/widgets/
/// 
/// Jalankan dengan coverage:
///   flutter test --coverage
/// 
/// STRUKTUR TEST:
/// 
/// test/
/// ├── widget_test.dart                 - Test dasar aplikasi
/// ├── core/
/// │   ├── models/
/// │   │   ├── product_test.dart        - Test model Product
/// │   │   ├── transaction_test.dart    - Test model Transaction
/// │   │   ├── category_test.dart       - Test model Category
/// │   │   ├── customer_test.dart       - Test model Customer
/// │   │   ├── settings_test.dart       - Test model Settings
/// │   │   └── financial_transaction_test.dart - Test model FinancialTransaction
/// │   ├── services/
/// │   │   └── security_service_test.dart - Test SecurityService
/// │   └── utils/
/// │       └── text_formatter_test.dart   - Test TextFormatter utility
/// └── widgets/
///     ├── basic_widget_test.dart       - Test widget dasar
///     ├── product_widget_test.dart     - Test widget produk
///     ├── transaction_widget_test.dart - Test widget transaksi
///     ├── menu_widget_test.dart        - Test widget menu & navigasi
///     ├── input_widget_test.dart       - Test widget form & input
///     └── ux_elements_test.dart        - Test UX Elements
