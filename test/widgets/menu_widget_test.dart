import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget test untuk menguji fitur menu dan navigasi
void main() {
  group('Bottom Navigation Tests', () {
    testWidgets('harus menampilkan bottom navigation dengan items', (
      WidgetTester tester,
    ) async {
      int selectedIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: const Center(child: Text('Content')),
                bottomNavigationBar: BottomNavigationBar(
                  currentIndex: selectedIndex,
                  onTap: (index) => setState(() => selectedIndex = index),
                  items: const [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.point_of_sale),
                      label: 'Kasir',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.dashboard),
                      label: 'Dashboard',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.inventory),
                      label: 'Produk',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.settings),
                      label: 'Pengaturan',
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // Verifikasi semua menu ditampilkan
      expect(find.text('Kasir'), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Produk'), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);
    });

    testWidgets('harus bisa berpindah tab', (WidgetTester tester) async {
      int selectedIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Center(child: Text('Tab $selectedIndex')),
                bottomNavigationBar: BottomNavigationBar(
                  currentIndex: selectedIndex,
                  onTap: (index) => setState(() => selectedIndex = index),
                  items: const [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.home),
                      label: 'Home',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.settings),
                      label: 'Settings',
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // Initial state
      expect(find.text('Tab 0'), findsOneWidget);

      // Tap Settings tab
      await tester.tap(find.text('Settings'));
      await tester.pump();

      // Should show Tab 1
      expect(find.text('Tab 1'), findsOneWidget);
    });
  });

  group('Drawer Menu Tests', () {
    testWidgets('harus bisa membuka drawer', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Menu Test')),
            drawer: Drawer(
              child: ListView(
                children: const [
                  DrawerHeader(child: Text('Kasiran POS')),
                  ListTile(leading: Icon(Icons.home), title: Text('Beranda')),
                  ListTile(
                    leading: Icon(Icons.inventory),
                    title: Text('Produk'),
                  ),
                  ListTile(
                    leading: Icon(Icons.receipt),
                    title: Text('Transaksi'),
                  ),
                  ListTile(
                    leading: Icon(Icons.settings),
                    title: Text('Pengaturan'),
                  ),
                ],
              ),
            ),
            body: const Center(child: Text('Content')),
          ),
        ),
      );

      // Open drawer
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      // Verify drawer items
      expect(find.text('Kasiran POS'), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Produk'), findsOneWidget);
      expect(find.text('Transaksi'), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);
    });

    testWidgets('harus bisa menutup drawer', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(),
            drawer: const Drawer(child: Center(child: Text('Drawer Content'))),
            body: const Center(child: Text('Body Content')),
          ),
        ),
      );

      // Open drawer
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      expect(find.text('Drawer Content'), findsOneWidget);

      // Close drawer by tapping outside
      await tester.tapAt(const Offset(400, 300));
      await tester.pumpAndSettle();

      expect(find.text('Drawer Content'), findsNothing);
      expect(find.text('Body Content'), findsOneWidget);
    });
  });

  group('Tab Bar Tests', () {
    testWidgets('harus menampilkan TabBar dengan tab items', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultTabController(
            length: 3,
            child: Scaffold(
              appBar: AppBar(
                bottom: const TabBar(
                  tabs: [
                    Tab(text: 'Harian'),
                    Tab(text: 'Mingguan'),
                    Tab(text: 'Bulanan'),
                  ],
                ),
              ),
              body: const TabBarView(
                children: [
                  Center(child: Text('Data Harian')),
                  Center(child: Text('Data Mingguan')),
                  Center(child: Text('Data Bulanan')),
                ],
              ),
            ),
          ),
        ),
      );

      // Verify all tabs
      expect(find.text('Harian'), findsOneWidget);
      expect(find.text('Mingguan'), findsOneWidget);
      expect(find.text('Bulanan'), findsOneWidget);

      // Initial tab content
      expect(find.text('Data Harian'), findsOneWidget);
    });

    testWidgets('harus bisa berpindah tab dengan tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultTabController(
            length: 2,
            child: Scaffold(
              appBar: AppBar(
                bottom: const TabBar(
                  tabs: [
                    Tab(text: 'Tab 1'),
                    Tab(text: 'Tab 2'),
                  ],
                ),
              ),
              body: const TabBarView(
                children: [
                  Center(child: Text('Content 1')),
                  Center(child: Text('Content 2')),
                ],
              ),
            ),
          ),
        ),
      );

      // Initial state
      expect(find.text('Content 1'), findsOneWidget);

      // Tap Tab 2
      await tester.tap(find.text('Tab 2'));
      await tester.pumpAndSettle();

      // Should show Content 2
      expect(find.text('Content 2'), findsOneWidget);
    });
  });

  group('PopupMenu Tests', () {
    testWidgets('harus menampilkan popup menu', (WidgetTester tester) async {
      String selectedOption = '';

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                appBar: AppBar(
                  actions: [
                    PopupMenuButton<String>(
                      onSelected: (value) =>
                          setState(() => selectedOption = value),
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Hapus'),
                        ),
                        const PopupMenuItem(
                          value: 'share',
                          child: Text('Bagikan'),
                        ),
                      ],
                    ),
                  ],
                ),
                body: Center(child: Text('Selected: $selectedOption')),
              );
            },
          ),
        ),
      );

      // Open popup menu
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();

      // Verify menu items
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
      expect(find.text('Bagikan'), findsOneWidget);

      // Select an option
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Selected: edit'), findsOneWidget);
    });
  });

  group('FloatingActionButton Tests', () {
    testWidgets('harus menampilkan FAB', (WidgetTester tester) async {
      bool fabPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const Center(child: Text('Content')),
            floatingActionButton: FloatingActionButton(
              onPressed: () => fabPressed = true,
              child: const Icon(Icons.add),
            ),
          ),
        ),
      );

      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();

      expect(fabPressed, true);
    });

    testWidgets('harus menampilkan Speed Dial FAB pattern', (
      WidgetTester tester,
    ) async {
      bool isExpanded = false;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: const Center(child: Text('Content')),
                floatingActionButton: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isExpanded) ...[
                      FloatingActionButton.small(
                        heroTag: 'camera',
                        onPressed: () {},
                        child: const Icon(Icons.camera_alt),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'gallery',
                        onPressed: () {},
                        child: const Icon(Icons.photo_library),
                      ),
                      const SizedBox(height: 8),
                    ],
                    FloatingActionButton(
                      heroTag: 'main',
                      onPressed: () => setState(() => isExpanded = !isExpanded),
                      child: Icon(isExpanded ? Icons.close : Icons.add),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // Initial state - not expanded
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt), findsNothing);

      // Tap to expand
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      // Should show expanded options
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt), findsOneWidget);
      expect(find.byIcon(Icons.photo_library), findsOneWidget);
    });
  });
}
