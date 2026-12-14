import 'dart:math';

/// Jarak garis lurus dalam km (LK-05), rumus Haversine dengan R = 6371 km,
/// sama dengan fungsi database `get_catalog`.
double haversineKm(double lat1, double lng1, double lat2, double lng2) {
  double radians(double degrees) => degrees * pi / 180;
  final sinLat = sin(radians(lat2 - lat1) / 2);
  final sinLng = sin(radians(lng2 - lng1) / 2);
  final a =
      sinLat * sinLat +
      cos(radians(lat1)) * cos(radians(lat2)) * sinLng * sinLng;
  // min menahan galat pembulatan di titik berseberangan agar asin tidak NaN.
  return 2 * 6371 * asin(min(1.0, sqrt(a)));
}
