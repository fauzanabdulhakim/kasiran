import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import '../platform/bluetooth_platform.dart';

/// Helper untuk mengelola izin Bluetooth secara akurat lintas versi Android & iOS
class BluetoothPermissionHelper {
  /// Cek apakah seluruh izin Bluetooth yang dibutuhkan sudah diberikan
  static Future<bool> checkBluetoothPermissions() async {
    if (kIsWeb) return false;
    if (Platform.isIOS) {
      final bt = await Permission.bluetooth.status;
      return bt.isGranted;
    }

    final sdkInt = await BluetoothPlatform.getAndroidSdkInt();
    if (sdkInt != null && sdkInt >= 31) {
      // Android 12+ (API 31+): cukup BLUETOOTH_SCAN & BLUETOOTH_CONNECT (tanpa lokasi)
      final scan = await Permission.bluetoothScan.status;
      final connect = await Permission.bluetoothConnect.status;
      return scan.isGranted && connect.isGranted;
    }

    // Android <= 11 (API <= 30): butuh izin lokasi untuk discovery Bluetooth
    final location = await Permission.location.status;
    return location.isGranted;
  }

  /// Minta izin Bluetooth sesuai versi OS (tidak meminta lokasi di Android 12+)
  static Future<PermissionResult> requestBluetoothPermissions() async {
    if (kIsWeb) return PermissionResult.denied;

    if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      if (status.isGranted) return PermissionResult.granted;
      if (status.isPermanentlyDenied) return PermissionResult.permanentlyDenied;
      return PermissionResult.denied;
    }

    final sdkInt = await BluetoothPlatform.getAndroidSdkInt();
    if (sdkInt != null && sdkInt >= 31) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();

      final scan = statuses[Permission.bluetoothScan]!;
      final connect = statuses[Permission.bluetoothConnect]!;

      if (scan.isGranted && connect.isGranted) {
        return PermissionResult.granted;
      }
      if (scan.isPermanentlyDenied || connect.isPermanentlyDenied) {
        return PermissionResult.permanentlyDenied;
      }
      return PermissionResult.denied;
    }

    final location = await Permission.location.request();
    if (location.isGranted) return PermissionResult.granted;
    if (location.isPermanentlyDenied) return PermissionResult.permanentlyDenied;
    return PermissionResult.denied;
  }

  /// Dialog penjelasan kebutuhan izin Bluetooth
  static Future<bool> showPermissionRationaleDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.bluetooth, color: Colors.blue),
            SizedBox(width: 12),
            Expanded(child: Text('Izin Bluetooth Diperlukan')),
          ],
        ),
        content: const Text(
          'Kasiran POS memerlukan izin Bluetooth untuk:\n\n'
          '• Mencari printer thermal Bluetooth yang tersedia\n'
          '• Menghubungkan printer dan mencetak struk transaksi\n\n'
          'Pada Android 11 ke bawah, sistem juga meminta izin Lokasi hanya untuk pemindaian perangkat Bluetooth terdekat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Berikan Izin'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  /// Dialog saat izin ditolak permanen — arahkan ke Pengaturan Aplikasi
  static Future<bool> showOpenSettingsDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 12),
            Expanded(child: Text('Izin Bluetooth Ditolak')),
          ],
        ),
        content: const Text(
          'Izin Bluetooth ditolak secara permanen. Untuk menggunakan printer thermal, aktifkan izin Perangkat Terdekat / Bluetooth di Pengaturan Aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );

    if (result == true) {
      await openAppSettings();
      return true;
    }
    return false;
  }

  /// Dialog informasi saat Bluetooth tidak aktif
  static Future<bool> showBluetoothOffDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.bluetooth_disabled, color: Colors.orange),
            SizedBox(width: 12),
            Expanded(child: Text('Bluetooth Tidak Aktif')),
          ],
        ),
        content: const Text(
          'Bluetooth perangkat saat ini tidak aktif. Silakan aktifkan Bluetooth terlebih dahulu di pengaturan perangkat untuk menghubungkan printer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Dialog panduan pairing printer
  static Future<void> showNoPairedDevicesDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.blue),
            SizedBox(width: 12),
            Expanded(child: Text('Belum Ada Printer Ter-pair')),
          ],
        ),
        content: const Text(
          'Belum ada printer Bluetooth yang dipasangkan (paired) dengan perangkat ini.\n\n'
          'Langkah-langkah:\n'
          '1. Nyalakan printer thermal Bluetooth Anda\n'
          '2. Buka Pengaturan → Bluetooth di perangkat\n'
          '3. Pasangkan (Pair) dengan printer Anda (PIN umum: 0000 atau 1234)\n'
          '4. Kembali ke Kasiran POS lalu tekan Muat Ulang',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await BluetoothPlatform.openBluetoothSettings();
            },
            child: const Text('Pengaturan Bluetooth'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }
}

/// Hasil permintaan izin
enum PermissionResult {
  granted,
  denied,
  permanentlyDenied,
}
