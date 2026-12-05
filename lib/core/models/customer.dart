import 'package:intl/intl.dart';

/// Model untuk pelanggan / member beserta potongan harga khusus member
class Customer {
  static const String discountTypePercent = 'percent';
  static const String discountTypeFixed = 'fixed';

  final String id;
  final String name;
  final String? phone;
  final String? email;

  /// Tipe potongan khusus member: `'percent'` (%) atau `'fixed'` (Rp)
  final String discountType;

  /// Nilai potongan khusus member (0-100 untuk persen, >= 0 untuk nominal Rp)
  final double discountValue;

  final int totalTransactions;
  final double totalSpent;
  final DateTime createdAt;
  final DateTime updatedAt;

  Customer({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.discountType = discountTypePercent,
    this.discountValue = 0,
    this.totalTransactions = 0,
    this.totalSpent = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Normalisasi tipe diskon agar selalu bernilai valid
  static String normalizeDiscountType(String? raw) {
    return raw == discountTypeFixed ? discountTypeFixed : discountTypePercent;
  }

  // Convert dari Map (SQLite) secara defensif agar tahan data null/legacy
  factory Customer.fromMap(Map<String, dynamic> map) {
    final now = DateTime.now();
    final type = normalizeDiscountType(map['discount_type'] as String?);
    final rawVal = (map['discount_value'] as num?)?.toDouble() ?? 0.0;
    final sanitizedVal = rawVal < 0
        ? 0.0
        : (type == discountTypePercent ? rawVal.clamp(0.0, 100.0) : rawVal);

    return Customer(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      discountType: type,
      discountValue: sanitizedVal,
      totalTransactions: (map['total_transactions'] as num?)?.toInt() ?? 0,
      totalSpent: (map['total_spent'] as num?)?.toDouble() ?? 0,
      createdAt: map['created_at'] is String
          ? (DateTime.tryParse(map['created_at'] as String) ?? now)
          : now,
      updatedAt: map['updated_at'] is String
          ? (DateTime.tryParse(map['updated_at'] as String) ?? now)
          : now,
    );
  }

  // Convert ke Map (SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'discount_type': normalizeDiscountType(discountType),
      'discount_value': discountValue < 0 ? 0.0 : discountValue,
      'total_transactions': totalTransactions,
      'total_spent': totalSpent,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Apakah member memiliki potongan harga khusus aktif
  bool get hasDiscount => discountValue > 0;

  bool get isPercentDiscount =>
      normalizeDiscountType(discountType) == discountTypePercent;

  bool get isFixedDiscount =>
      normalizeDiscountType(discountType) == discountTypeFixed;

  /// Hitung nominal potongan Rupiah untuk subtotal tertentu (terbulatkan & tidak melebihi subtotal)
  double calculateDiscount(double subtotal) {
    if (subtotal <= 0 || discountValue <= 0) return 0;
    final double rawDiscount;
    if (isPercentDiscount) {
      final pct = discountValue.clamp(0.0, 100.0);
      rawDiscount = (subtotal * pct / 100.0).roundToDouble();
    } else {
      rawDiscount = discountValue.roundToDouble();
    }
    return rawDiscount.clamp(0.0, subtotal).roundToDouble();
  }

  /// Label ringkas potongan khusus member (contoh: "10%", "7.5%", "Rp 5.000")
  String get discountLabel {
    if (!hasDiscount) return 'Tidak ada';
    if (isPercentDiscount) {
      final isWhole = discountValue == discountValue.roundToDouble();
      final text = isWhole
          ? discountValue.toStringAsFixed(0)
          : discountValue.toStringAsFixed(1);
      return '$text%';
    }
    return 'Rp ${NumberFormat('#,###', 'id_ID').format(discountValue.round())}';
  }

  // Rata-rata spending per transaksi
  double get averageSpent {
    if (totalTransactions == 0) return 0;
    return totalSpent / totalTransactions;
  }

  // Copy with (mendukung penghapusan phone secara eksplisit)
  Customer copyWith({
    String? id,
    String? name,
    String? phone,
    bool clearPhone = false,
    String? email,
    String? discountType,
    double? discountValue,
    int? totalTransactions,
    double? totalSpent,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: clearPhone ? null : (phone ?? this.phone),
      email: email ?? this.email,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      totalTransactions: totalTransactions ?? this.totalTransactions,
      totalSpent: totalSpent ?? this.totalSpent,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'Customer{id: $id, name: $name, phone: $phone, discount: $discountLabel}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Customer && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
