/// Lokasi pengambilan petani (tabel `pickup_locations`, LK-01).
class PickupLocation {
  const PickupLocation({
    required this.farmerId,
    required this.lat,
    required this.lng,
    required this.landmark,
    required this.openingHours,
  });

  final String farmerId;
  final double lat;
  final double lng;
  final String landmark;
  final String openingHours;

  factory PickupLocation.fromJson(Map<String, dynamic> json) => PickupLocation(
    farmerId: json['farmer_id'] as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    landmark: json['landmark'] as String,
    openingHours: json['opening_hours'] as String,
  );
}
