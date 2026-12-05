import 'dart:async';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../models/transaction.dart';
import '../services/settings_service.dart';

/// Service cetak struk thermal menggunakan `print_bluetooth_thermal` + `esc_pos_utils_plus`
/// Mendukung penuh ukuran kertas 58mm (32 karakter) dan 80mm (48 karakter),
/// timeout koneksi, serta tanpa fallback berbahaya ke perangkat Bluetooth acak.
class ReceiptPrinterService {
  static final ReceiptPrinterService _instance =
      ReceiptPrinterService._internal();
  factory ReceiptPrinterService() => _instance;
  ReceiptPrinterService._internal();

  static const String _prefPrinterName = 'connected_printer_name';
  static const String _prefPrinterAddress = 'connected_printer_address';

  /// Cek status koneksi aktual ke printer Bluetooth
  Future<bool> isPrinterConnected() async {
    try {
      return await PrintBluetoothThermal.connectionStatus
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      return false;
    }
  }

  /// Ambil informasi printer tersimpan dari SharedPreferences
  Future<Map<String, String>?> getSavedPrinterInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final printerName = prefs.getString(_prefPrinterName);
      final printerAddress = prefs.getString(_prefPrinterAddress);

      if (printerName != null &&
          printerAddress != null &&
          printerAddress.isNotEmpty) {
        return {
          'name': printerName,
          'address': printerAddress,
        };
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Simpan informasi printer yang berhasil terhubung
  Future<void> savePrinterInfo({
    required String name,
    required String address,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefPrinterName, name);
    await prefs.setString(_prefPrinterAddress, address);
  }

  /// Hapus informasi printer tersimpan
  Future<void> clearSavedPrinterInfo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefPrinterName);
    await prefs.remove(_prefPrinterAddress);
  }

  /// Hubungkan ke printer berdasarkan alamat MAC dengan timeout 10 detik
  Future<bool> connectToAddress(String macAddress, {String? name}) async {
    try {
      final btEnabled = await PrintBluetoothThermal.bluetoothEnabled
          .timeout(const Duration(seconds: 4));
      if (!btEnabled) return false;

      final connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: macAddress,
      ).timeout(const Duration(seconds: 10));

      if (connected && name != null) {
        await savePrinterInfo(name: name, address: macAddress);
      }
      return connected;
    } catch (_) {
      return false;
    }
  }

  /// Pastikan printer tersimpan benar-benar terhubung (TIDAK pernah fallback ke device acak!)
  Future<bool> ensureConnected() async {
    try {
      if (await isPrinterConnected()) {
        return true;
      }

      final printerInfo = await getSavedPrinterInfo();
      if (printerInfo == null) {
        return false;
      }

      final targetAddress = printerInfo['address']!;
      final pairedDevices = await PrintBluetoothThermal.pairedBluetooths
          .timeout(const Duration(seconds: 5));

      final exists = pairedDevices.any((d) => d.macAdress == targetAddress);
      if (!exists) {
        return false;
      }

      return await connectToAddress(targetAddress);
    } catch (_) {
      return false;
    }
  }

  /// Format teks rata kiri-kanan sesuai lebar kolom kertas (32 untuk 58mm, 48 untuk 80mm)
  static String formatLeftRight(String left, String right, {required int width}) {
    final totalLength = left.length + right.length;
    if (totalLength >= width) {
      return '$left $right';
    }
    final spaces = ' ' * (width - totalLength);
    return '$left$spaces$right';
  }

  /// Membangun payload byte ESC/POS berdasarkan ukuran kertas (58mm / 80mm)
  Future<List<int>> buildReceiptBytes({
    required Transaction transaction,
    required String storeName,
    required String storeAddress,
    required String printerType,
  }) async {
    final is80mm = printerType == AppConstants.printer80mm;
    final paperSize = is80mm ? PaperSize.mm80 : PaperSize.mm58;
    final lineWidth = is80mm ? 48 : 32;
    final profile = await CapabilityProfile.load();
    final generator = Generator(paperSize, profile);
    final currency = NumberFormat('#,###', 'id_ID');

    final List<int> bytes = [];
    final eqLine = '=' * lineWidth;
    final dashLine = '-' * lineWidth;

    bytes.addAll(generator.reset());
    bytes.addAll(generator.text(eqLine, styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(
      generator.text(
        storeName.isNotEmpty ? storeName : 'KASIRAN POS',
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
        ),
      ),
    );
    if (storeAddress.isNotEmpty) {
      bytes.addAll(
        generator.text(
          storeAddress,
          styles: const PosStyles(align: PosAlign.center),
        ),
      );
    }
    bytes.addAll(generator.text(eqLine, styles: const PosStyles(align: PosAlign.center)));

    bytes.addAll(generator.text('No  : ${transaction.transactionId}'));
    bytes.addAll(
      generator.text(
        'Tgl : ${DateFormat('dd/MM/yyyy HH:mm').format(transaction.timestamp)}',
      ),
    );
    if (transaction.customerName != null &&
        transaction.customerName!.trim().isNotEmpty) {
      bytes.addAll(
        generator.text('Plg : ${transaction.customerName!.trim()}'),
      );
    }

    bytes.addAll(generator.text(dashLine));

    for (final item in transaction.items) {
      bytes.addAll(
        generator.text(
          item.productName,
          styles: const PosStyles(bold: true),
        ),
      );
      final qtyDetail =
          '${item.quantity} x Rp ${currency.format(item.price)}${item.discount > 0 ? ' (-${item.discount.toStringAsFixed(0)}%)' : ''}';
      final itemTotal = 'Rp ${currency.format(item.lineTotal)}';
      bytes.addAll(
        generator.text(
          formatLeftRight(qtyDetail, itemTotal, width: lineWidth),
        ),
      );
    }

    bytes.addAll(generator.text(dashLine));

    final calculatedSubtotal = transaction.items.fold<double>(
      0.0,
      (sum, item) => sum + item.lineTotal,
    );
    bytes.addAll(
      generator.text(
        formatLeftRight(
          'Subtotal',
          'Rp ${currency.format(calculatedSubtotal)}',
          width: lineWidth,
        ),
      ),
    );

    if (transaction.discount > 0) {
      bytes.addAll(
        generator.text(
          formatLeftRight(
            'Potongan',
            '-Rp ${currency.format(transaction.discount)}',
            width: lineWidth,
          ),
        ),
      );
    }

    bytes.addAll(generator.text(dashLine));
    bytes.addAll(
      generator.text(
        formatLeftRight(
          'TOTAL',
          'Rp ${currency.format(transaction.total)}',
          width: lineWidth,
        ),
        styles: const PosStyles(bold: true),
      ),
    );
    bytes.addAll(
      generator.text(
        formatLeftRight(
          'Bayar',
          'Rp ${currency.format(transaction.paymentAmount)}',
          width: lineWidth,
        ),
      ),
    );
    bytes.addAll(
      generator.text(
        formatLeftRight(
          'Kembalian',
          'Rp ${currency.format(transaction.changeAmount)}',
          width: lineWidth,
        ),
      ),
    );

    bytes.addAll(generator.text(eqLine, styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(
      generator.text(
        'Terima Kasih',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ),
    );
    bytes.addAll(
      generator.text(
        'Silakan Datang Kembali',
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    bytes.addAll(generator.text('Powered by Kasiran POS', styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.feed(3));
    bytes.addAll(generator.cut());

    return bytes;
  }

  /// Cetak struk transaksi ke printer thermal Bluetooth dengan await & timeout
  Future<void> printReceipt(Transaction transaction) async {
    final connected = await ensureConnected();
    if (!connected) {
      throw Exception(
        'Printer tidak terhubung. Silakan hubungkan printer di menu Pengaturan → Hubungkan Printer.',
      );
    }

    final settings = await SettingsService().getSettings();
    final bytes = await buildReceiptBytes(
      transaction: transaction,
      storeName: settings.storeName ?? 'Kasiran POS',
      storeAddress: settings.storeAddress ?? '',
      printerType: settings.printerType,
    );

    final ok = await PrintBluetoothThermal.writeBytes(bytes)
        .timeout(const Duration(seconds: 12));
    if (!ok) {
      throw Exception('Gagal mengirim data struk ke printer Bluetooth.');
    }
  }

  /// Cetak struk uji coba (Test Print) sesuai ukuran kertas 58mm/80mm
  Future<void> printTestReceipt() async {
    final connected = await isPrinterConnected();
    if (!connected) {
      throw Exception('Printer belum terhubung.');
    }

    final settings = await SettingsService().getSettings();
    final is80mm = settings.printerType == AppConstants.printer80mm;
    final paperSize = is80mm ? PaperSize.mm80 : PaperSize.mm58;
    final lineWidth = is80mm ? 48 : 32;
    final profile = await CapabilityProfile.load();
    final generator = Generator(paperSize, profile);

    final List<int> bytes = [];
    bytes.addAll(generator.reset());
    bytes.addAll(generator.text('=' * lineWidth, styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(
      generator.text(
        'TES CETAK KASIRAN POS',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ),
    );
    bytes.addAll(
      generator.text(
        'Ukuran Kertas: ${settings.printerType} ($lineWidth kolom)',
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    bytes.addAll(
      generator.text(
        DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now()),
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    bytes.addAll(generator.text('=' * lineWidth, styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(
      generator.text(
        'Printer siap digunakan!',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ),
    );
    bytes.addAll(generator.feed(3));
    bytes.addAll(generator.cut());

    final ok = await PrintBluetoothThermal.writeBytes(bytes)
        .timeout(const Duration(seconds: 10));
    if (!ok) {
      throw Exception('Gagal mengirim data tes cetak ke printer.');
    }
  }

  /// Putuskan koneksi printer
  Future<void> disconnect() async {
    try {
      await PrintBluetoothThermal.disconnect
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }
}
