import 'package:nyayur/core/data/product_unit.dart';

/// Model produk pada katalog pembeli dari hasil RPC `public.get_catalog`
/// maupun detail produk dari tabel `products`.
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    this.farmerAvatarPath,
    required this.farmerLat,
    required this.farmerLng,
    required this.name,
    required this.price,
    required this.unit,
    this.unitNote,
    required this.stock,
    required this.photoPaths,
    required this.createdAt,
    this.distanceKm,
    this.categoryName,
    this.description,
  });

  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    return CatalogProduct(
      id: json['id'] as String,
      farmerId: json['farmer_id'] as String,
      farmerName: json['farmer_name'] as String,
      farmerAvatarPath: json['farmer_avatar_path'] as String?,
      farmerLat: (json['farmer_lat'] as num).toDouble(),
      farmerLng: (json['farmer_lng'] as num).toDouble(),
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
      unit: ProductUnit.values.byName(json['unit'] as String),
      unitNote: json['unit_note'] as String?,
      stock: (json['stock'] as num).toInt(),
      photoPaths: List<String>.from(json['photo_paths'] as List<dynamic>),
      createdAt: DateTime.parse(json['created_at'] as String),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
    );
  }

  /// Memetakan baris query relasional tabel `products` untuk halaman detail (S10).
  factory CatalogProduct.fromDetailJson(Map<String, dynamic> json) {
    final category = json['categories'] as Map<String, dynamic>?;
    final profile = json['profiles'] as Map<String, dynamic>;
    final rawPickup = profile['pickup_locations'];
    final pickup = switch (rawPickup) {
      Map<String, dynamic>() => rawPickup,
      List<dynamic>() when rawPickup.isNotEmpty =>
        rawPickup.first as Map<String, dynamic>,
      _ => throw StateError('Lokasi pengambilan petani belum tersedia'),
    };

    return CatalogProduct(
      id: json['id'] as String,
      farmerId: json['farmer_id'] as String,
      farmerName: profile['full_name'] as String,
      farmerAvatarPath: profile['avatar_path'] as String?,
      farmerLat: (pickup['lat'] as num).toDouble(),
      farmerLng: (pickup['lng'] as num).toDouble(),
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
      unit: ProductUnit.values.byName(json['unit'] as String),
      unitNote: json['unit_note'] as String?,
      stock: (json['stock'] as num).toInt(),
      photoPaths: List<String>.from(json['photo_paths'] as List<dynamic>),
      createdAt: DateTime.parse(json['created_at'] as String),
      categoryName: category?['name'] as String?,
      description: json['description'] as String?,
    );
  }

  /// Memetakan baris produk aktif seorang petani untuk halaman Profil Toko (S11).
  factory CatalogProduct.fromStoreProductJson(
    Map<String, dynamic> json, {
    required String farmerId,
    required String farmerName,
    String? farmerAvatarPath,
    required double farmerLat,
    required double farmerLng,
  }) {
    final category = json['categories'] as Map<String, dynamic>?;
    return CatalogProduct(
      id: json['id'] as String,
      farmerId: (json['farmer_id'] as String?) ?? farmerId,
      farmerName: farmerName,
      farmerAvatarPath: farmerAvatarPath,
      farmerLat: farmerLat,
      farmerLng: farmerLng,
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
      unit: ProductUnit.values.byName(json['unit'] as String),
      unitNote: json['unit_note'] as String?,
      stock: (json['stock'] as num).toInt(),
      photoPaths: List<String>.from(json['photo_paths'] as List<dynamic>),
      createdAt: DateTime.parse(json['created_at'] as String),
      categoryName: category?['name'] as String?,
      description: json['description'] as String?,
    );
  }

  final String id;
  final String farmerId;
  final String farmerName;
  final String? farmerAvatarPath;
  final double farmerLat;
  final double farmerLng;
  final String name;
  final int price;
  final ProductUnit unit;
  final String? unitNote;
  final int stock;
  final List<String> photoPaths;
  final DateTime createdAt;
  final double? distanceKm;
  final String? categoryName;
  final String? description;
}
