import 'package:nyayur/core/data/product_unit.dart';

/// Item keranjang lokal per akun (KR-01) beserta status hasil penyegaran
/// dari server (KR-05).
class CartItem {
  const CartItem({
    required this.productId,
    required this.quantity,
    required this.name,
    this.photoUrl,
    required this.price,
    required this.unit,
    required this.stock,
    required this.farmerId,
    required this.farmerName,
    this.farmerLat,
    this.farmerLng,
    required this.updatedAt,
    this.priceUpdated = false,
    this.stockNotice,
    this.available = true,
  });

  final String productId;
  final int quantity;
  final String name;
  final String? photoUrl;
  final int price;
  final ProductUnit unit;
  final int stock;
  final String farmerId;
  final String farmerName;
  final double? farmerLat;
  final double? farmerLng;
  final DateTime updatedAt;
  final bool priceUpdated;
  final String? stockNotice;
  final bool available;

  int get subtotal => price * quantity;
  bool get isOutOfStock => available && stock <= 0;
  bool get isUnavailable => !available;
  bool get canCheckout =>
      available && stock > 0 && quantity > 0 && quantity <= stock;

  CartItem copyWith({
    int? quantity,
    String? name,
    String? photoUrl,
    bool clearPhotoUrl = false,
    int? price,
    ProductUnit? unit,
    int? stock,
    String? farmerId,
    String? farmerName,
    double? farmerLat,
    double? farmerLng,
    DateTime? updatedAt,
    bool? priceUpdated,
    String? stockNotice,
    bool clearStockNotice = false,
    bool? available,
  }) => CartItem(
    productId: productId,
    quantity: quantity ?? this.quantity,
    name: name ?? this.name,
    photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
    price: price ?? this.price,
    unit: unit ?? this.unit,
    stock: stock ?? this.stock,
    farmerId: farmerId ?? this.farmerId,
    farmerName: farmerName ?? this.farmerName,
    farmerLat: farmerLat ?? this.farmerLat,
    farmerLng: farmerLng ?? this.farmerLng,
    updatedAt: updatedAt ?? this.updatedAt,
    priceUpdated: priceUpdated ?? this.priceUpdated,
    stockNotice: clearStockNotice ? null : (stockNotice ?? this.stockNotice),
    available: available ?? this.available,
  );

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'quantity': quantity,
    'name': name,
    'photo_url': photoUrl,
    'price': price,
    'unit': unit.name,
    'stock': stock,
    'farmer_id': farmerId,
    'farmer_name': farmerName,
    'farmer_lat': farmerLat,
    'farmer_lng': farmerLng,
    'updated_at': updatedAt.toIso8601String(),
    'price_updated': priceUpdated,
    'stock_notice': stockNotice,
    'available': available,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    productId: json['product_id'] as String,
    quantity: json['quantity'] as int,
    name: json['name'] as String,
    photoUrl: json['photo_url'] as String?,
    price: json['price'] as int,
    unit: ProductUnit.values.byName(json['unit'] as String),
    stock: json['stock'] as int,
    farmerId: json['farmer_id'] as String,
    farmerName: json['farmer_name'] as String,
    farmerLat: (json['farmer_lat'] as num?)?.toDouble(),
    farmerLng: (json['farmer_lng'] as num?)?.toDouble(),
    updatedAt: DateTime.parse(json['updated_at'] as String),
    priceUpdated: json['price_updated'] as bool? ?? false,
    stockNotice: json['stock_notice'] as String?,
    available: json['available'] as bool? ?? true,
  );
}
