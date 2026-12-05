import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// InputFormatter untuk memformat nominal uang secara otomatis dengan pemisah ribuan titik
/// Contoh: 1000 -> 1.000, 2500 -> 2.500, 1500000 -> 1.500.000
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  static final NumberFormat _formatter = NumberFormat('#,###', 'id_ID');

  /// Format angka (int/double) menjadi string ribuan bertitik (tanpa desimal)
  static String formatNumber(num value) {
    if (value <= 0) return '';
    return _formatter.format(value.round());
  }

  /// Format string angka mentah menjadi string ribuan bertitik
  static String formatDigits(String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return '';

    // Hilangkan angka nol berlebih di depan (mis. "00500" -> "500", tetap jaga "0")
    final normalized = digitsOnly.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final parsed = int.tryParse(normalized);
    if (parsed == null) {
      // Fallback aman untuk angka sangat besar melebihi int64
      final buffer = StringBuffer();
      for (int i = 0; i < normalized.length; i++) {
        final posFromRight = normalized.length - i;
        if (i > 0 && posFromRight % 3 == 0) {
          buffer.write('.');
        }
        buffer.write(normalized[i]);
      }
      return buffer.toString();
    }
    return _formatter.format(parsed);
  }

  /// Parse string berformat ribuan ("2.500") kembali menjadi double (2500.0)
  static double? parseToDouble(String? formatted) {
    if (formatted == null) return null;
    final digitsOnly = formatted.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return double.tryParse(digitsOnly);
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newText = newValue.text;
    if (newText.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Hitung jumlah digit di sebelah kiri kursor agar posisi kursor tetap natural
    final selectionEnd = newValue.selection.end.clamp(0, newText.length);
    final digitsBeforeCursor = newText
        .substring(0, selectionEnd)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;

    final formatted = formatDigits(newText);

    // Cari offset kursor baru berdasarkan jumlah digit di sebelah kiri kursor
    int newCursorOffset = 0;
    int seenDigits = 0;
    for (int i = 0; i < formatted.length; i++) {
      if (seenDigits >= digitsBeforeCursor) break;
      if (formatted.codeUnitAt(i) >= 48 && formatted.codeUnitAt(i) <= 57) {
        seenDigits++;
      }
      newCursorOffset = i + 1;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: newCursorOffset.clamp(0, formatted.length),
      ),
    );
  }
}
