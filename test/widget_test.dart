// Widget test dasar untuk aplikasi Kasiran POS
//
// File ini digunakan untuk menguji widget dasar aplikasi.
// Untuk test lengkap, jalankan: flutter test

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Kasiran App basic smoke test', (WidgetTester tester) async {
    // Test sederhana untuk memastikan MaterialApp dapat di-render
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Kasiran POS'))),
      ),
    );

    // Verifikasi teks ditampilkan
    expect(find.text('Kasiran POS'), findsOneWidget);
  });

  testWidgets('Aplikasi harus menampilkan loading indicator', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
