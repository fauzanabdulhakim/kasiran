import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget test untuk menguji komponen UI dasar aplikasi Kasiran
void main() {
  group('Basic Widget Tests', () {
    testWidgets('MaterialApp harus ter-render dengan benar', (
      WidgetTester tester,
    ) async {
      // Arrange & Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: Text('Kasiran POS'))),
        ),
      );

      // Assert
      expect(find.text('Kasiran POS'), findsOneWidget);
    });

    testWidgets('AppBar harus menampilkan judul dengan benar', (
      WidgetTester tester,
    ) async {
      // Arrange & Act
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Dashboard')),
            body: const Center(child: Text('Content')),
          ),
        ),
      );

      // Assert
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('Button harus merespons tap', (WidgetTester tester) async {
      // Arrange
      bool buttonPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ElevatedButton(
              onPressed: () {
                buttonPressed = true;
              },
              child: const Text('Tap Me'),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Tap Me'));
      await tester.pump();

      // Assert
      expect(buttonPressed, true);
    });

    testWidgets('TextField harus menerima input', (WidgetTester tester) async {
      // Arrange
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Nama Produk'),
            ),
          ),
        ),
      );

      // Act
      await tester.enterText(find.byType(TextField), 'Nasi Goreng');
      await tester.pump();

      // Assert
      expect(controller.text, 'Nasi Goreng');
    });

    testWidgets('ListView harus menampilkan items', (
      WidgetTester tester,
    ) async {
      // Arrange
      final items = ['Item 1', 'Item 2', 'Item 3'];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                return ListTile(title: Text(items[index]));
              },
            ),
          ),
        ),
      );

      // Assert
      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 2'), findsOneWidget);
      expect(find.text('Item 3'), findsOneWidget);
    });
  });

  group('Form Validation Tests', () {
    testWidgets('Form harus menampilkan error untuk field kosong', (
      WidgetTester tester,
    ) async {
      // Arrange
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: TextFormField(
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Field tidak boleh kosong';
                  }
                  return null;
                },
                decoration: const InputDecoration(labelText: 'Nama'),
              ),
            ),
          ),
        ),
      );

      // Act - validate form with empty field
      formKey.currentState!.validate();
      await tester.pump();

      // Assert
      expect(find.text('Field tidak boleh kosong'), findsOneWidget);
    });

    testWidgets('Form harus valid jika field terisi', (
      WidgetTester tester,
    ) async {
      // Arrange
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: TextFormField(
                initialValue: 'Test Value',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Field tidak boleh kosong';
                  }
                  return null;
                },
                decoration: const InputDecoration(labelText: 'Nama'),
              ),
            ),
          ),
        ),
      );

      // Act
      final isValid = formKey.currentState!.validate();
      await tester.pump();

      // Assert
      expect(isValid, true);
      expect(find.text('Field tidak boleh kosong'), findsNothing);
    });
  });

  group('Navigation Tests', () {
    testWidgets('Navigator harus bisa push halaman baru', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const Scaffold(
                        body: Center(child: Text('Halaman Baru')),
                      ),
                    ),
                  );
                },
                child: const Text('Go to Next Page'),
              ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Go to Next Page'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Halaman Baru'), findsOneWidget);
    });

    testWidgets('Navigator harus bisa pop kembali', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(
                          leading: BackButton(
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                        body: const Center(child: Text('Halaman Kedua')),
                      ),
                    ),
                  );
                },
                child: const Text('Next'),
              ),
            ),
          ),
        ),
      );

      // Navigate to second page
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Halaman Kedua'), findsOneWidget);

      // Go back
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('Next'), findsOneWidget);
    });
  });

  group('Dialog Tests', () {
    testWidgets('AlertDialog harus ditampilkan dan bisa ditutup', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Konfirmasi'),
                      content: const Text('Apakah Anda yakin?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Batal'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Ya'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ),
      );

      // Act - show dialog
      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      // Assert - dialog shown
      expect(find.text('Konfirmasi'), findsOneWidget);
      expect(find.text('Apakah Anda yakin?'), findsOneWidget);

      // Act - close dialog
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Assert - dialog closed
      expect(find.text('Konfirmasi'), findsNothing);
    });
  });

  group('Snackbar Tests', () {
    testWidgets('Snackbar harus ditampilkan dengan pesan', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Berhasil disimpan!')),
                  );
                },
                child: const Text('Show Snackbar'),
              ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Show Snackbar'));
      await tester.pump();

      // Assert
      expect(find.text('Berhasil disimpan!'), findsOneWidget);
    });
  });

  group('Dark Mode Tests', () {
    testWidgets('App harus mendukung dark mode', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode: ThemeMode.dark,
          home: const Scaffold(body: Center(child: Text('Dark Mode Test'))),
        ),
      );

      // Assert
      final MaterialApp app = tester.widget(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
    });

    testWidgets('App harus mendukung light mode', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode: ThemeMode.light,
          home: const Scaffold(body: Center(child: Text('Light Mode Test'))),
        ),
      );

      // Assert
      final MaterialApp app = tester.widget(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);
    });
  });

  group('Responsive Layout Tests', () {
    testWidgets('Layout harus beradaptasi dengan ukuran layar kecil', (
      WidgetTester tester,
    ) async {
      // Arrange - small screen (phone)
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 600) {
                  return const Text('Mobile Layout');
                } else {
                  return const Text('Tablet Layout');
                }
              },
            ),
          ),
        ),
      );

      // Assert
      expect(find.text('Mobile Layout'), findsOneWidget);

      // Reset view size
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
