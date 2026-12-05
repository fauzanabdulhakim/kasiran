/// Model untuk pengaturan aplikasi
class Settings {
  final String id;
  final String? storeName;
  final String? storeAddress;
  final String? storeLogo; // base64 encoded
  final String themeMode; // 'light' atau 'dark'
  final String printerType; // '58mm' atau '80mm'
  final String? googleAccountId;
  final DateTime? lastSync;
  final String businessMode; // mode bisnis

  Settings({
    this.id = 'default',
    this.storeName,
    this.storeAddress,
    this.storeLogo,
    this.themeMode = 'light',
    this.printerType = '58mm',
    this.googleAccountId,
    this.lastSync,
    this.businessMode = 'general',
  });

  // Convert dari Map (SQLite)
  factory Settings.fromMap(Map<String, dynamic> map) {
    return Settings(
      id: map['id'] as String? ?? 'default',
      storeName: map['store_name'] as String?,
      storeAddress: map['store_address'] as String?,
      storeLogo: map['store_logo'] as String?,
      themeMode: map['theme_mode'] as String? ?? 'light',
      printerType: map['printer_type'] as String? ?? '58mm',
      googleAccountId: map['google_account_id'] as String?,
      lastSync: map['last_sync'] != null
          ? DateTime.parse(map['last_sync'] as String)
          : null,
      businessMode: map['business_mode'] as String? ?? 'general',
    );
  }

  // Convert ke Map (SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'store_name': storeName,
      'store_address': storeAddress,
      'store_logo': storeLogo,
      'theme_mode': themeMode,
      'printer_type': printerType,
      'google_account_id': googleAccountId,
      'last_sync': lastSync?.toIso8601String(),
      'business_mode': businessMode,
    };
  }

  // Copy with
  Settings copyWith({
    String? id,
    String? storeName,
    String? storeAddress,
    String? storeLogo,
    String? themeMode,
    String? printerType,
    String? googleAccountId,
    DateTime? lastSync,
    String? businessMode,
  }) {
    return Settings(
      id: id ?? this.id,
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      storeLogo: storeLogo ?? this.storeLogo,
      themeMode: themeMode ?? this.themeMode,
      printerType: printerType ?? this.printerType,
      googleAccountId: googleAccountId ?? this.googleAccountId,
      lastSync: lastSync ?? this.lastSync,
      businessMode: businessMode ?? this.businessMode,
    );
  }

  @override
  String toString() {
    return 'Settings{storeName: $storeName, themeMode: $themeMode, businessMode: $businessMode}';
  }
}
