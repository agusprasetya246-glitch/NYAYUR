import 'package:nyayur/core/data/product_unit.dart';

/// Baris tabel `order_items` (ARCHITECTURE 4.3).
class OrderItem {
  const OrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  final String id;
  final String orderId;
  final String productId;
  final String productName;
  final ProductUnit unit;
  final int price;
  final int quantity;
  final int subtotal;

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_id': orderId,
    'product_id': productId,
    'product_name': productName,
    'unit': unit.name,
    'price': price,
    'quantity': quantity,
    'subtotal': subtotal,
  };

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    id: json['id'] as String,
    orderId: json['order_id'] as String,
    productId: json['product_id'] as String,
    productName: json['product_name'] as String,
    unit: ProductUnit.values.byName(json['unit'] as String),
    price: json['price'] as int,
    quantity: json['quantity'] as int,
    subtotal:
        json['subtotal'] as int? ??
        (json['price'] as int) * (json['quantity'] as int),
  );
}
