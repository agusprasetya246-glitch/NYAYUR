import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/features/farmer_products/models/pickup_location.dart';

void main() {
  test('fromJson memetakan kolom pickup_locations dengan benar', () {
    final location = PickupLocation.fromJson({
      'farmer_id': 'farmer-1',
      'lat': -8.112,
      'lng': 115.088,
      'landmark': 'Depan balai desa',
      'opening_hours': 'Setiap hari 07.00–17.00',
    });

    expect(location.farmerId, 'farmer-1');
    expect(location.lat, -8.112);
    expect(location.lng, 115.088);
    expect(location.landmark, 'Depan balai desa');
    expect(location.openingHours, 'Setiap hari 07.00–17.00');
  });
}
