import 'package:latlong2/latlong.dart';

/// Model pin petani pada Peta Petani Terdekat (S12) dari hasil RPC
/// `public.get_farmer_map`.
class FarmerMapPin {
  const FarmerMapPin({
    required this.farmerId,
    required this.farmerName,
    this.farmerAvatarPath,
    required this.farmerLat,
    required this.farmerLng,
    required this.productCount,
    this.distanceKm,
  });

  factory FarmerMapPin.fromJson(Map<String, dynamic> json) {
    return FarmerMapPin(
      farmerId: json['farmer_id'] as String,
      farmerName: json['farmer_name'] as String,
      farmerAvatarPath: json['farmer_avatar_path'] as String?,
      farmerLat: (json['farmer_lat'] as num).toDouble(),
      farmerLng: (json['farmer_lng'] as num).toDouble(),
      productCount: (json['product_count'] as num).toInt(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
    );
  }

  final String farmerId;
  final String farmerName;
  final String? farmerAvatarPath;
  final double farmerLat;
  final double farmerLng;
  final int productCount;
  final double? distanceKm;

  /// Koordinat lokasi pengambilan petani untuk pin peta.
  LatLng get position => LatLng(farmerLat, farmerLng);
}
