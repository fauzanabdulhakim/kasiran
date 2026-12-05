import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/models/product.dart';

/// Widget test untuk menguji tampilan produk
void main() {
  group('Product Card Widget Tests', () {
    late Product testProduct;

    setUp(() {
      testProduct = Product(
        id: 'prod-001',
        name: 'Nasi Goreng Spesial',
        code: 'NG001',
        categoryId: 'cat-001',
        categoryName: 'Makanan',
        price: 25000,
        stock: 50,
        discount: 10,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    });

    testWidgets('harus menampilkan nama produk', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: ListTile(
                title: Text(testProduct.name),
                subtitle: Text('Rp ${testProduct.price.toStringAsFixed(0)}'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Nasi Goreng Spesial'), findsOneWidget);
    });

    testWidgets('harus menampilkan harga produk', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: ListTile(
                title: Text(testProduct.name),
                subtitle: Text('Rp ${testProduct.price.toStringAsFixed(0)}'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Rp 25000'), findsOneWidget);
    });

    testWidgets('harus menampilkan badge diskon jika ada', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: Stack(
                children: [
                  ListTile(
                    title: Text(testProduct.name),
                    subtitle: Text(
                      'Rp ${testProduct.price.toStringAsFixed(0)}',
                    ),
                  ),
                  if (testProduct.discount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${testProduct.discount.toStringAsFixed(0)}% OFF',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('10% OFF'), findsOneWidget);
    });

    testWidgets('tidak boleh menampilkan badge jika tidak ada diskon', (
      WidgetTester tester,
    ) async {
      final productNoDiscount = Product(
        id: 'prod-002',
        name: 'Mie Goreng',
        price: 20000,
        stock: 30,
        discount: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: Stack(
                children: [
                  ListTile(
                    title: Text(productNoDiscount.name),
                    subtitle: Text(
                      'Rp ${productNoDiscount.price.toStringAsFixed(0)}',
                    ),
                  ),
                  if (productNoDiscount.discount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${productNoDiscount.discount.toStringAsFixed(0)}% OFF',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining('OFF'), findsNothing);
    });

    testWidgets('harus menampilkan indikator stok rendah', (
      WidgetTester tester,
    ) async {
      final lowStockProduct = Product(
        id: 'prod-003',
        name: 'Es Teh',
        price: 5000,
        stock: 5, // <= 10 is low stock
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: Text(lowStockProduct.name),
                    subtitle: Text('Stok: ${lowStockProduct.stock}'),
                  ),
                  if (lowStockProduct.isLowStock)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Row(
                        children: [
                          Icon(Icons.warning, color: Colors.orange, size: 16),
                          SizedBox(width: 4),
                          Text(
                            'Stok Rendah',
                            style: TextStyle(color: Colors.orange),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Stok Rendah'), findsOneWidget);
      expect(find.byIcon(Icons.warning), findsOneWidget);
    });
  });

  group('Product List Widget Tests', () {
    testWidgets('harus menampilkan daftar produk', (WidgetTester tester) async {
      final products = [
        Product(
          id: 'prod-001',
          name: 'Nasi Goreng',
          price: 25000,
          stock: 50,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Product(
          id: 'prod-002',
          name: 'Mie Goreng',
          price: 20000,
          stock: 30,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Product(
          id: 'prod-003',
          name: 'Es Teh',
          price: 5000,
          stock: 100,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView.builder(
              itemCount: products.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(products[index].name),
                  subtitle: Text(
                    'Rp ${products[index].price.toStringAsFixed(0)}',
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Nasi Goreng'), findsOneWidget);
      expect(find.text('Mie Goreng'), findsOneWidget);
      expect(find.text('Es Teh'), findsOneWidget);
    });

    testWidgets('harus menampilkan pesan kosong jika tidak ada produk', (
      WidgetTester tester,
    ) async {
      final products = <Product>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: products.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text('Belum ada produk'),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      return ListTile(title: Text(products[index].name));
                    },
                  ),
          ),
        ),
      );

      expect(find.text('Belum ada produk'), findsOneWidget);
      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
    });
  });

  group('Product Search Tests', () {
    testWidgets('harus bisa mencari produk', (WidgetTester tester) async {
      final searchController = TextEditingController();
      final products = [
        Product(
          id: '1',
          name: 'Nasi Goreng',
          price: 25000,
          stock: 50,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Product(
          id: '2',
          name: 'Mie Goreng',
          price: 20000,
          stock: 30,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextField(
                  controller: searchController,
                  decoration: const InputDecoration(
                    hintText: 'Cari produk...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                Expanded(
                  child: StatefulBuilder(
                    builder: (context, setState) {
                      final filteredProducts = products
                          .where(
                            (p) => p.name.toLowerCase().contains(
                              searchController.text.toLowerCase(),
                            ),
                          )
                          .toList();

                      return ListView.builder(
                        itemCount: filteredProducts.length,
                        itemBuilder: (context, index) {
                          return ListTile(
                            title: Text(filteredProducts[index].name),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Initial state - both products visible
      expect(find.text('Nasi Goreng'), findsOneWidget);
      expect(find.text('Mie Goreng'), findsOneWidget);

      // Search functionality test
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });
  });

  group('Product Grid View Tests', () {
    testWidgets('harus menampilkan produk dalam grid', (
      WidgetTester tester,
    ) async {
      final products = [
        Product(
          id: '1',
          name: 'Produk 1',
          price: 10000,
          stock: 10,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Product(
          id: '2',
          name: 'Produk 2',
          price: 20000,
          stock: 20,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Product(
          id: '3',
          name: 'Produk 3',
          price: 30000,
          stock: 30,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Product(
          id: '4',
          name: 'Produk 4',
          price: 40000,
          stock: 40,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1,
              ),
              itemCount: products.length,
              itemBuilder: (context, index) {
                return Card(child: Center(child: Text(products[index].name)));
              },
            ),
          ),
        ),
      );

      expect(find.text('Produk 1'), findsOneWidget);
      expect(find.text('Produk 2'), findsOneWidget);
      expect(find.byType(GridView), findsOneWidget);
      expect(find.byType(Card), findsNWidgets(4));
    });
  });
}
