import 'package:latlong2/latlong.dart';

import 'package:nyayur/features/catalog/models/catalog_product.dart';

/// Model profil toko petani beserta lokasi pengambilan dan daftar produk aktifnya (S11).
class FarmerStore {
  const FarmerStore({
    required this.id,
    required this.fullName,
    required this.phone,
    this.avatarPath,
    this.bio,
    required this.lat,
    required this.lng,
    required this.landmark,
    required this.openingHours,
    this.products = const [],
  });

  /// Memetakan baris `profiles` (beserta relasi `pickup_locations`) dan daftar
  /// baris `products` milik petani menjadi [FarmerStore].
  factory FarmerStore.fromJson(
    Map<String, dynamic> json, {
    List<Map<String, dynamic>>? productRows,
  }) {
    final rawPickup = json['pickup_locations'];
    final pickup = switch (rawPickup) {
      Map<String, dynamic>() => rawPickup,
      List<dynamic>() when rawPickup.isNotEmpty =>
        rawPickup.first as Map<String, dynamic>,
      _ => throw StateError('Lokasi pengambilan petani belum tersedia'),
    };

    final id = json['id'] as String;
    final fullName = json['full_name'] as String;
    final avatarPath = json['avatar_path'] as String?;
    final lat = (pickup['lat'] as num).toDouble();
    final lng = (pickup['lng'] as num).toDouble();

    final rawProducts =
        productRows ??
        (json['products'] as List<dynamic>? ?? const <dynamic>[]).map(
          (row) => row as Map<String, dynamic>,
        );

    return FarmerStore(
      id: id,
      fullName: fullName,
      phone: json['phone'] as String,
      avatarPath: avatarPath,
      bio: json['bio'] as String?,
      lat: lat,
      lng: lng,
      landmark: pickup['landmark'] as String,
      openingHours: pickup['opening_hours'] as String,
      products: List<CatalogProduct>.unmodifiable(
        rawProducts.map(
          (row) => CatalogProduct.fromStoreProductJson(
            row,
            farmerId: id,
            farmerName: fullName,
            farmerAvatarPath: avatarPath,
            farmerLat: lat,
            farmerLng: lng,
          ),
        ),
      ),
    );
  }

  final String id;
  final String fullName;
  final String phone;
  final String? avatarPath;
  final String? bio;
  final double lat;
  final double lng;
  final String landmark;
  final String openingHours;
  final List<CatalogProduct> products;

  /// Koordinat lokasi pengambilan petani untuk `MapPreview` dan perhitungan jarak.
  LatLng get position => LatLng(lat, lng);
}
