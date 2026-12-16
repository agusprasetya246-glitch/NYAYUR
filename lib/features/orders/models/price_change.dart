/// Perubahan harga, stok, atau ketersediaan yang dikembalikan RPC
/// `place_orders` (PS-02, ARCHITECTURE 4.4.1).
class PriceChange {
  const PriceChange({
    required this.productId,
    this.name,
    this.price,
    this.stock,
    required this.available,
  });

  final String productId;
  final String? name;
  final int? price;
  final int? stock;
  final bool available;

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'name': name,
    'price': price,
    'stock': stock,
    'available': available,
  };

  factory PriceChange.fromJson(Map<String, dynamic> json) => PriceChange(
    productId: json['product_id'] as String,
    name: json['name'] as String?,
    price: json['price'] as int?,
    stock: json['stock'] as int?,
    available: json['available'] as bool? ?? false,
  );
}
