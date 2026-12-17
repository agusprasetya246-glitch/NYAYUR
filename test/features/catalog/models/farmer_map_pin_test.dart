import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/features/catalog/models/farmer_map_pin.dart';

void main() {
  Map<String, dynamic> samplePinJson({
    String? avatarPath = 'farmer-1/avatar.jpg',
    Object farmerLat = -8.112,
    Object farmerLng = 115.088,
    Object productCount = 3,
    Object? distanceKm = 1.45,
  }) {
    return {
      'farmer_id': '11111111-1111-4111-8111-111111111111',
      'farmer_name': 'Made Sutama',
      'farmer_avatar_path': avatarPath,
      'farmer_lat': farmerLat,
      'farmer_lng': farmerLng,
      'product_count': productCount,
      'distance_km': distanceKm,
    };
  }

  test('konstruktor menyimpan seluruh field dan koordinat position', () {
    const pin = FarmerMapPin(
      farmerId: 'farmer-1',
      farmerName: 'Made Sutama',
      farmerAvatarPath: 'farmer-1/avatar.jpg',
      farmerLat: -8.112,
      farmerLng: 115.088,
      productCount: 4,
      distanceKm: 0.85,
    );

    expect(pin.farmerId, 'farmer-1');
    expect(pin.farmerName, 'Made Sutama');
    expect(pin.farmerAvatarPath, 'farmer-1/avatar.jpg');
    expect(pin.farmerLat, -8.112);
    expect(pin.farmerLng, 115.088);
    expect(pin.productCount, 4);
    expect(pin.distanceKm, 0.85);
    expect(pin.position, const LatLng(-8.112, 115.088));
  });

  test('fromJson membaca seluruh kolom RPC get_farmer_map dengan benar', () {
    final pin = FarmerMapPin.fromJson(samplePinJson());

    expect(pin.farmerId, '11111111-1111-4111-8111-111111111111');
    expect(pin.farmerName, 'Made Sutama');
    expect(pin.farmerAvatarPath, 'farmer-1/avatar.jpg');
    expect(pin.farmerLat, -8.112);
    expect(pin.farmerLng, 115.088);
    expect(pin.productCount, 3);
    expect(pin.distanceKm, 1.45);
  });

  test('fromJson menerima field nullable bernilai null dan angka bulat', () {
    final pin = FarmerMapPin.fromJson(
      samplePinJson(
        avatarPath: null,
        farmerLat: -8,
        farmerLng: 115,
        productCount: 1,
        distanceKm: null,
      ),
    );

    expect(pin.farmerAvatarPath, isNull);
    expect(pin.distanceKm, isNull);
    expect(pin.farmerLat, -8.0);
    expect(pin.farmerLng, 115.0);
    expect(pin.productCount, 1);

    final zeroDistance = FarmerMapPin.fromJson(samplePinJson(distanceKm: 0));
    expect(zeroDistance.distanceKm, 0.0);
  });
}
