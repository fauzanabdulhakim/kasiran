import 'package:flutter/services.dart';

class BluetoothPlatform {
  static const MethodChannel _channel = MethodChannel('kasiran/bluetooth');

  static Future<int?> getAndroidSdkInt() async {
    try {
      final int? result = await _channel.invokeMethod<int>('getAndroidSdkInt');
      return result;
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, String>>> getBondedDevices() async {
    try {
      final List<dynamic>? result = await _channel.invokeMethod<List<dynamic>>('getBondedDevices');
      if (result == null) return [];
      return result
          .whereType<Map>()
          .map((m) => m.map((key, value) => MapEntry(key.toString(), value?.toString() ?? '')))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<Map<String, String>>> scanDevices() async {
    try {
      final List<dynamic>? result = await _channel.invokeMethod<List<dynamic>>('scanDevices');
      if (result == null) return [];
      return result
          .whereType<Map>()
          .map((m) => m.map((key, value) => MapEntry(key.toString(), value?.toString() ?? '')))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> openBluetoothSettings() async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>('openBluetoothSettings');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
