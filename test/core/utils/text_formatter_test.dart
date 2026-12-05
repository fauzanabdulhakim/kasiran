import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/utils/text_formatter.dart';

/// Unit test untuk utility TextFormatter
void main() {
  group('TextFormatter Utility Tests', () {
    group('capitalizeWords Tests', () {
      test('harus mengkapitalisasi setiap kata', () {
        expect(TextFormatter.capitalizeWords('nasi goreng'), 'Nasi Goreng');
        expect(
          TextFormatter.capitalizeWords('mie goreng special'),
          'Mie Goreng Special',
        );
      });

      test('harus menangani huruf kapital yang sudah ada', () {
        expect(TextFormatter.capitalizeWords('NASI GORENG'), 'Nasi Goreng');
        expect(TextFormatter.capitalizeWords('NaSi GoReNg'), 'Nasi Goreng');
      });

      test('harus menangani string dengan satu kata', () {
        expect(TextFormatter.capitalizeWords('nasi'), 'Nasi');
        expect(TextFormatter.capitalizeWords('MAKANAN'), 'Makanan');
      });

      test('harus menangani string kosong', () {
        expect(TextFormatter.capitalizeWords(''), '');
      });

      test('harus menangani string dengan spasi ganda', () {
        expect(TextFormatter.capitalizeWords('nasi  goreng'), 'Nasi  Goreng');
      });

      test('harus menangani string dengan spasi di awal/akhir', () {
        expect(TextFormatter.capitalizeWords(' nasi goreng '), ' Nasi Goreng ');
      });

      test('harus menangani string dengan huruf kecil semua', () {
        expect(
          TextFormatter.capitalizeWords('ayam bakar madu'),
          'Ayam Bakar Madu',
        );
      });

      test('harus menangani string dengan angka', () {
        expect(TextFormatter.capitalizeWords('paket 1 hemat'), 'Paket 1 Hemat');
        expect(TextFormatter.capitalizeWords('123abc'), '123abc');
      });

      test('harus menangani string dengan karakter khusus', () {
        expect(
          TextFormatter.capitalizeWords("nasi goreng (special)"),
          "Nasi Goreng (special)",
        );
        expect(
          TextFormatter.capitalizeWords('mie goreng - pedas'),
          'Mie Goreng - Pedas',
        );
      });

      test('harus menangani string dengan satu huruf per kata', () {
        expect(TextFormatter.capitalizeWords('a b c'), 'A B C');
      });
    });

    group('capitalizeSentence Tests', () {
      test('harus mengkapitalisasi huruf pertama saja', () {
        expect(TextFormatter.capitalizeSentence('nasi goreng'), 'Nasi goreng');
        expect(
          TextFormatter.capitalizeSentence('mie goreng special'),
          'Mie goreng special',
        );
      });

      test('harus menangani huruf kapital yang sudah ada', () {
        expect(TextFormatter.capitalizeSentence('NASI GORENG'), 'NASI GORENG');
      });

      test('harus menangani string dengan satu kata', () {
        expect(TextFormatter.capitalizeSentence('nasi'), 'Nasi');
      });

      test('harus menangani string kosong', () {
        expect(TextFormatter.capitalizeSentence(''), '');
      });

      test('harus menangani string yang sudah kapital di awal', () {
        expect(TextFormatter.capitalizeSentence('Nasi goreng'), 'Nasi goreng');
      });

      test('harus menangani string dengan satu huruf', () {
        expect(TextFormatter.capitalizeSentence('a'), 'A');
        expect(TextFormatter.capitalizeSentence('A'), 'A');
      });

      test('harus menangani string dengan spasi di awal', () {
        expect(
          TextFormatter.capitalizeSentence(' nasi goreng'),
          ' nasi goreng',
        );
      });

      test('harus menangani string dengan angka di awal', () {
        expect(
          TextFormatter.capitalizeSentence('1 paket nasi'),
          '1 paket nasi',
        );
      });

      test('harus menangani string dengan karakter khusus di awal', () {
        expect(
          TextFormatter.capitalizeSentence('(nasi goreng)'),
          '(nasi goreng)',
        );
      });
    });

    group('Edge Cases', () {
      test('harus menangani karakter unicode', () {
        expect(TextFormatter.capitalizeWords('café latte'), 'Café Latte');
      });

      test('harus menangani emoji', () {
        expect(TextFormatter.capitalizeWords('🍕 pizza'), '🍕 Pizza');
      });

      test('harus menangani tab dan newline secara graceful', () {
        // Tab dianggap sebagai karakter biasa, bukan pemisah kata
        expect(TextFormatter.capitalizeWords('nasi\tgoreng'), 'Nasi\tgoreng');
      });

      test('harus menangani string sangat panjang', () {
        final longString = List.generate(100, (i) => 'kata').join(' ');
        final result = TextFormatter.capitalizeWords(longString);

        expect(result.split(' ').every((word) => word == 'Kata'), true);
      });
    });

    group('Real World Examples', () {
      test('harus memformat nama produk dengan benar', () {
        expect(
          TextFormatter.capitalizeWords('nasi goreng spesial'),
          'Nasi Goreng Spesial',
        );
        expect(TextFormatter.capitalizeWords('es teh manis'), 'Es Teh Manis');
        expect(
          TextFormatter.capitalizeWords('ayam geprek level 5'),
          'Ayam Geprek Level 5',
        );
      });

      test('harus memformat nama kategori dengan benar', () {
        expect(TextFormatter.capitalizeWords('makanan utama'), 'Makanan Utama');
        expect(
          TextFormatter.capitalizeWords('minuman dingin'),
          'Minuman Dingin',
        );
        expect(
          TextFormatter.capitalizeWords('snack dan camilan'),
          'Snack Dan Camilan',
        );
      });

      test('harus memformat nama pelanggan dengan benar', () {
        expect(TextFormatter.capitalizeWords('john doe'), 'John Doe');
        expect(TextFormatter.capitalizeWords('AHMAD YANI'), 'Ahmad Yani');
        expect(TextFormatter.capitalizeWords('siti nurbaya'), 'Siti Nurbaya');
      });
    });
  });
}
