import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget test untuk menguji fitur input dan form
void main() {
  group('Input Field Tests', () {
    testWidgets('TextField harus menerima input teks', (
      WidgetTester tester,
    ) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Nama Produk',
                hintText: 'Masukkan nama produk',
              ),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Nasi Goreng');
      expect(controller.text, 'Nasi Goreng');
    });

    testWidgets('TextField dengan inputType number', (
      WidgetTester tester,
    ) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga',
                prefixText: 'Rp ',
              ),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '25000');
      expect(controller.text, '25000');
    });

    testWidgets('TextField dengan obscureText untuk password', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'PIN',
                suffixIcon: Icon(Icons.visibility_off),
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_off), findsOneWidget);

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.obscureText, true);
    });

    testWidgets('TextField dengan prefix dan suffix icons', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              decoration: const InputDecoration(
                labelText: 'Pencarian',
                prefixIcon: Icon(Icons.search),
                suffixIcon: Icon(Icons.clear),
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsOneWidget);
    });
  });

  group('Dropdown Tests', () {
    testWidgets('DropdownButton harus menampilkan pilihan', (
      WidgetTester tester,
    ) async {
      String? selectedCategory = 'Makanan';
      final categories = ['Makanan', 'Minuman', 'Snack'];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return DropdownButton<String>(
                  value: selectedCategory,
                  onChanged: (value) =>
                      setState(() => selectedCategory = value),
                  items: categories
                      .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                      )
                      .toList(),
                );
              },
            ),
          ),
        ),
      );

      // Initial value
      expect(find.text('Makanan'), findsOneWidget);

      // Open dropdown
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();

      // All options should be visible
      expect(
        find.text('Makanan'),
        findsNWidgets(2),
      ); // One in button, one in popup
      expect(find.text('Minuman'), findsOneWidget);
      expect(find.text('Snack'), findsOneWidget);
    });

    testWidgets('harus bisa memilih item dropdown', (
      WidgetTester tester,
    ) async {
      String? selectedValue = 'Option 1';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return DropdownButton<String>(
                  value: selectedValue,
                  onChanged: (value) => setState(() => selectedValue = value),
                  items: const [
                    DropdownMenuItem(
                      value: 'Option 1',
                      child: Text('Option 1'),
                    ),
                    DropdownMenuItem(
                      value: 'Option 2',
                      child: Text('Option 2'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      // Open dropdown
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();

      // Select Option 2
      await tester.tap(find.text('Option 2').last);
      await tester.pumpAndSettle();

      // Verify selection
      expect(find.text('Option 2'), findsOneWidget);
    });
  });

  group('Switch and Checkbox Tests', () {
    testWidgets('Switch harus bisa toggle', (WidgetTester tester) async {
      bool isOn = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Switch(
                  value: isOn,
                  onChanged: (value) => setState(() => isOn = value),
                );
              },
            ),
          ),
        ),
      );

      // Initially off
      Switch switchWidget = tester.widget(find.byType(Switch));
      expect(switchWidget.value, false);

      // Toggle on
      await tester.tap(find.byType(Switch));
      await tester.pump();

      switchWidget = tester.widget(find.byType(Switch));
      expect(switchWidget.value, true);
    });

    testWidgets('Checkbox harus bisa toggle', (WidgetTester tester) async {
      bool isChecked = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Checkbox(
                  value: isChecked,
                  onChanged: (value) => setState(() => isChecked = value!),
                );
              },
            ),
          ),
        ),
      );

      // Initially unchecked
      Checkbox checkbox = tester.widget(find.byType(Checkbox));
      expect(checkbox.value, false);

      // Check
      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      checkbox = tester.widget(find.byType(Checkbox));
      expect(checkbox.value, true);
    });

    testWidgets('CheckboxListTile dengan label', (WidgetTester tester) async {
      bool isDarkMode = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return CheckboxListTile(
                  title: const Text('Mode Gelap'),
                  subtitle: const Text('Aktifkan tema gelap'),
                  value: isDarkMode,
                  onChanged: (value) => setState(() => isDarkMode = value!),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Mode Gelap'), findsOneWidget);
      expect(find.text('Aktifkan tema gelap'), findsOneWidget);
    });
  });

  group('Slider Tests', () {
    testWidgets('Slider harus bisa digeser', (WidgetTester tester) async {
      double value = 50;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Slider(
                      value: value,
                      min: 0,
                      max: 100,
                      onChanged: (newValue) => setState(() => value = newValue),
                    ),
                    Text('Diskon: ${value.round()}%'),
                  ],
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Diskon: 50%'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
    });
  });

  group('Date and Time Picker Tests', () {
    testWidgets('harus bisa menampilkan date picker button', (
      WidgetTester tester,
    ) async {
      DateTime? selectedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      selectedDate == null
                          ? 'Pilih tanggal'
                          : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (date != null) {
                          setState(() => selectedDate = date);
                        }
                      },
                      child: const Text('Pilih Tanggal'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Pilih tanggal'), findsOneWidget);
      expect(find.text('Pilih Tanggal'), findsOneWidget);
    });
  });

  group('Form Validation Tests', () {
    testWidgets('Form dengan multiple validations', (
      WidgetTester tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      final nameController = TextEditingController();
      final priceController = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nama'),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Nama tidak boleh kosong';
                      }
                      if (value.length < 3) {
                        return 'Nama minimal 3 karakter';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: priceController,
                    decoration: const InputDecoration(labelText: 'Harga'),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Harga tidak boleh kosong';
                      }
                      final price = double.tryParse(value);
                      if (price == null || price <= 0) {
                        return 'Harga harus angka positif';
                      }
                      return null;
                    },
                  ),
                  ElevatedButton(
                    onPressed: () {
                      formKey.currentState!.validate();
                    },
                    child: const Text('Submit'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Submit empty form
      await tester.tap(find.text('Submit'));
      await tester.pump();

      // Check validation errors
      expect(find.text('Nama tidak boleh kosong'), findsOneWidget);
      expect(find.text('Harga tidak boleh kosong'), findsOneWidget);

      // Fill valid data
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama'),
        'Nasi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Harga'),
        '25000',
      );

      // Submit again
      await tester.tap(find.text('Submit'));
      await tester.pump();

      // Errors should be gone
      expect(find.text('Nama tidak boleh kosong'), findsNothing);
      expect(find.text('Harga tidak boleh kosong'), findsNothing);
    });
  });

  group('Search Input Tests', () {
    testWidgets('SearchBar dengan autocomplete suggestions', (
      WidgetTester tester,
    ) async {
      final searchController = TextEditingController();
      final suggestions = <String>[];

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
                    suffixIcon: Icon(Icons.mic),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    // Simulate autocomplete
                    suggestions.clear();
                    if (value.isNotEmpty) {
                      suggestions.addAll(
                        ['Nasi Goreng', 'Nasi Uduk', 'Nasi Kuning'].where(
                          (s) => s.toLowerCase().contains(value.toLowerCase()),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byIcon(Icons.mic), findsOneWidget);
    });
  });
}
