/// Model untuk transaksi
class Transaction {
  final String id;
  final String transactionId; // ID unik untuk struk (TXN20231009001)
  final double subtotal;
  final double discount;
  final double total;
  final double paymentAmount;
  final double changeAmount;
  final String? customerId;
  final String? customerName;
  final DateTime timestamp;
  final List<TransactionItem> items;

  Transaction({
    required this.id,
    required this.transactionId,
    required this.subtotal,
    this.discount = 0,
    required this.total,
    required this.paymentAmount,
    required this.changeAmount,
    this.customerId,
    this.customerName,
    required this.timestamp,
    this.items = const [],
  });

  // Convert dari Map (SQLite)
  factory Transaction.fromMap(Map<String, dynamic> map,
      {List<TransactionItem>? items}) {
    return Transaction(
      id: map['id'] as String,
      transactionId: map['transaction_id'] as String,
      subtotal: (map['subtotal'] as num).toDouble(),
      discount: (map['discount'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num).toDouble(),
      paymentAmount: (map['payment_amount'] as num).toDouble(),
      changeAmount: (map['change_amount'] as num).toDouble(),
      customerId: map['customer_id'] as String?,
      customerName: map['customer_name'] as String?,
      timestamp: DateTime.parse(map['timestamp'] as String),
      items: items ?? [],
    );
  }

  // Convert ke Map (SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'subtotal': subtotal,
      'discount': discount,
      'total': total,
      'payment_amount': paymentAmount,
      'change_amount': changeAmount,
      'customer_id': customerId,
      'customer_name': customerName,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  // Copy with
  Transaction copyWith({
    String? id,
    String? transactionId,
    double? subtotal,
    double? discount,
    double? total,
    double? paymentAmount,
    double? changeAmount,
    String? customerId,
    String? customerName,
    DateTime? timestamp,
    List<TransactionItem>? items,
  }) {
    return Transaction(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      total: total ?? this.total,
      paymentAmount: paymentAmount ?? this.paymentAmount,
      changeAmount: changeAmount ?? this.changeAmount,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      timestamp: timestamp ?? this.timestamp,
      items: items ?? this.items,
    );
  }

  @override
  String toString() {
    return 'Transaction{id: $transactionId, total: $total, timestamp: $timestamp}';
  }
}

/// Model untuk item dalam transaksi
class TransactionItem {
  final String id;
  final String transactionId;
  final String productId;
  final String productName;
  final int quantity;
  final double price;
  final double discount; // dalam persen

  TransactionItem({
    required this.id,
    required this.transactionId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
    this.discount = 0,
  });

  // Convert dari Map (SQLite)
  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      id: map['id'] as String,
      transactionId: map['transaction_id'] as String,
      productId: map['product_id'] as String,
      productName: map['product_name'] as String,
      quantity: map['quantity'] as int,
      price: (map['price'] as num).toDouble(),
      discount: (map['discount'] as num?)?.toDouble() ?? 0,
    );
  }

  // Convert ke Map (SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'price': price,
      'discount': discount,
    };
  }

  // Hitung total untuk item ini (dibulatkan per satuan ke Rupiah terdekat agar bebas drift floating-point)
  double get lineTotal {
    final priceAfterDiscount = (price - (price * discount / 100)).roundToDouble();
    return (priceAfterDiscount * quantity).roundToDouble();
  }

  // Copy with
  TransactionItem copyWith({
    String? id,
    String? transactionId,
    String? productId,
    String? productName,
    int? quantity,
    double? price,
    double? discount,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      discount: discount ?? this.discount,
    );
  }

  @override
  String toString() {
    return 'TransactionItem{product: $productName, qty: $quantity, price: $price}';
  }
}
