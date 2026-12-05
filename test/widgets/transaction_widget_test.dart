import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/models/transaction.dart';

/// Widget test untuk menguji tampilan transaksi dan kasir
void main() {
  group('Transaction Display Widget Tests', () {
    late Transaction testTransaction;

    setUp(() {
      testTransaction = Transaction(
        id: 'uuid-001',
        transactionId: 'TXN20240101120000',
        subtotal: 70000,
        discount: 5000,
        total: 65000,
        paymentAmount: 100000,
        changeAmount: 35000,
        customerId: 'cust-001',
        customerName: 'John Doe',
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        items: [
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
            productName: 'Es Teh',
            quantity: 2,
            price: 5000,
            discount: 0,
          ),
        ],
      );
    });

    testWidgets('harus menampilkan ID transaksi', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: ListTile(
                title: Text(testTransaction.transactionId),
                subtitle: Text('Total: Rp ${testTransaction.total}'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('TXN20240101120000'), findsOneWidget);
    });

    testWidgets('harus menampilkan total transaksi', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Subtotal: Rp ${testTransaction.subtotal}'),
                    Text('Diskon: Rp ${testTransaction.discount}'),
                    const Divider(),
                    Text(
                      'Total: Rp ${testTransaction.total}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Subtotal: Rp 70000.0'), findsOneWidget);
      expect(find.text('Diskon: Rp 5000.0'), findsOneWidget);
      expect(find.text('Total: Rp 65000.0'), findsOneWidget);
    });

    testWidgets('harus menampilkan kembalian', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Bayar: Rp ${testTransaction.paymentAmount}'),
                    Text(
                      'Kembalian: Rp ${testTransaction.changeAmount}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Bayar: Rp 100000.0'), findsOneWidget);
      expect(find.text('Kembalian: Rp 35000.0'), findsOneWidget);
    });

    testWidgets('harus menampilkan nama pelanggan jika ada', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (testTransaction.customerName != null)
                      Row(
                        children: [
                          const Icon(Icons.person, size: 16),
                          const SizedBox(width: 4),
                          Text('Pelanggan: ${testTransaction.customerName}'),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Pelanggan: John Doe'), findsOneWidget);
      expect(find.byIcon(Icons.person), findsOneWidget);
    });
  });

  group('Cart Widget Tests', () {
    testWidgets('harus menampilkan item dalam keranjang', (
      WidgetTester tester,
    ) async {
      final cartItems = [
        TransactionItem(
          id: 'item-001',
          transactionId: '',
          productId: 'prod-001',
          productName: 'Nasi Goreng',
          quantity: 2,
          price: 25000,
          discount: 0,
        ),
        TransactionItem(
          id: 'item-002',
          transactionId: '',
          productId: 'prod-002',
          productName: 'Es Teh',
          quantity: 3,
          price: 5000,
          discount: 0,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView.builder(
              itemCount: cartItems.length,
              itemBuilder: (context, index) {
                final item = cartItems[index];
                return ListTile(
                  title: Text(item.productName),
                  subtitle: Text('${item.quantity} x Rp ${item.price}'),
                  trailing: Text('Rp ${item.lineTotal}'),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Nasi Goreng'), findsOneWidget);
      expect(find.text('Es Teh'), findsOneWidget);
      expect(find.text('2 x Rp 25000.0'), findsOneWidget);
      expect(find.text('3 x Rp 5000.0'), findsOneWidget);
    });

    testWidgets('harus menampilkan total keranjang', (
      WidgetTester tester,
    ) async {
      final cartItems = [
        TransactionItem(
          id: 'item-001',
          transactionId: '',
          productId: 'prod-001',
          productName: 'Nasi Goreng',
          quantity: 2,
          price: 25000,
          discount: 0,
        ),
      ];

      final total = cartItems.fold(0.0, (sum, item) => sum + item.lineTotal);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      return ListTile(title: Text(item.productName));
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.grey[200],
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total:',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Rp $total',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Total:'), findsOneWidget);
      expect(find.text('Rp 50000.0'), findsOneWidget);
    });

    testWidgets('harus menampilkan pesan keranjang kosong', (
      WidgetTester tester,
    ) async {
      final cartItems = <TransactionItem>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: cartItems.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text('Keranjang kosong'),
                        SizedBox(height: 8),
                        Text(
                          'Tambahkan produk untuk memulai transaksi',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) => Container(),
                  ),
          ),
        ),
      );

      expect(find.text('Keranjang kosong'), findsOneWidget);
      expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
    });
  });

  group('Quantity Controls Widget Tests', () {
    testWidgets('harus menampilkan kontrol quantity', (
      WidgetTester tester,
    ) async {
      int quantity = 1;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: quantity > 1
                          ? () => setState(() => quantity--)
                          : null,
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '$quantity',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () => setState(() => quantity++),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
      expect(find.byIcon(Icons.add_circle_outline), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('tombol tambah harus menambah quantity', (
      WidgetTester tester,
    ) async {
      int quantity = 1;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: quantity > 1
                          ? () => setState(() => quantity--)
                          : null,
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '$quantity',
                        textAlign: TextAlign.center,
                        key: const Key('quantity_text'),
                      ),
                    ),
                    IconButton(
                      key: const Key('add_button'),
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () => setState(() => quantity++),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      // Initial quantity
      expect(find.text('1'), findsOneWidget);

      // Tap add button
      await tester.tap(find.byKey(const Key('add_button')));
      await tester.pump();

      // Quantity should increase
      expect(find.text('2'), findsOneWidget);
    });
  });

  group('Payment Input Widget Tests', () {
    testWidgets('harus menampilkan input pembayaran', (
      WidgetTester tester,
    ) async {
      final paymentController = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    controller: paymentController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Jumlah Bayar',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {},
                    child: const Text('Proses Pembayaran'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Jumlah Bayar'), findsOneWidget);
      expect(find.text('Proses Pembayaran'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('harus bisa input nominal pembayaran', (
      WidgetTester tester,
    ) async {
      final paymentController = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              controller: paymentController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Jumlah Bayar'),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '100000');
      await tester.pump();

      expect(paymentController.text, '100000');
    });
  });

  group('Quick Amount Buttons Tests', () {
    testWidgets('harus menampilkan tombol nominal cepat', (
      WidgetTester tester,
    ) async {
      final quickAmounts = [50000, 100000, 200000, 500000];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Wrap(
              spacing: 8,
              children: quickAmounts.map((amount) {
                return ElevatedButton(
                  onPressed: () {},
                  child: Text('Rp ${amount ~/ 1000}K'),
                );
              }).toList(),
            ),
          ),
        ),
      );

      expect(find.text('Rp 50K'), findsOneWidget);
      expect(find.text('Rp 100K'), findsOneWidget);
      expect(find.text('Rp 200K'), findsOneWidget);
      expect(find.text('Rp 500K'), findsOneWidget);
    });
  });

  group('Transaction History Widget Tests', () {
    testWidgets('harus menampilkan riwayat transaksi', (
      WidgetTester tester,
    ) async {
      final transactions = [
        Transaction(
          id: '1',
          transactionId: 'TXN001',
          subtotal: 50000,
          total: 50000,
          paymentAmount: 50000,
          changeAmount: 0,
          timestamp: DateTime(2024, 1, 1),
        ),
        Transaction(
          id: '2',
          transactionId: 'TXN002',
          subtotal: 75000,
          total: 75000,
          paymentAmount: 100000,
          changeAmount: 25000,
          timestamp: DateTime(2024, 1, 2),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Riwayat Transaksi')),
            body: ListView.builder(
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final txn = transactions[index];
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.receipt)),
                  title: Text(txn.transactionId),
                  subtitle: Text('Rp ${txn.total}'),
                  trailing: const Icon(Icons.chevron_right),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Riwayat Transaksi'), findsOneWidget);
      expect(find.text('TXN001'), findsOneWidget);
      expect(find.text('TXN002'), findsOneWidget);
      expect(find.byIcon(Icons.receipt), findsNWidgets(2));
    });
  });
}
