import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';

class _FakeGeolocator extends GeolocatorPlatform {
  _FakeGeolocator({
    this.serviceEnabled = true,
    this.permission = LocationPermission.whileInUse,
    this.afterRequest = LocationPermission.whileInUse,
    this.position,
  });

  final bool serviceEnabled;
  final LocationPermission permission;
  final LocationPermission afterRequest;
  final Position? position;
  int requests = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return afterRequest;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => position ?? (throw TimeoutException('GPS tanpa sinyal'));
}

void main() {
  const service = LocationService();

  _FakeGeolocator useFake(_FakeGeolocator fake) =>
      GeolocatorPlatform.instance = fake;

  group('requestAccess', () {
    test('GPS mati menjadi serviceDisabled tanpa meminta izin', () async {
      final fake = useFake(_FakeGeolocator(serviceEnabled: false));

      expect(await service.requestAccess(), LocationStatus.serviceDisabled);
      expect(fake.requests, 0);
    });

    test('izin sudah diberikan tidak diminta lagi', () async {
      final fake = useFake(_FakeGeolocator());

      expect(await service.requestAccess(), LocationStatus.granted);
      expect(fake.requests, 0);
    });

    test('izin belum diberikan diminta, lalu diberikan', () async {
      final fake = useFake(
        _FakeGeolocator(permission: LocationPermission.denied),
      );

      expect(await service.requestAccess(), LocationStatus.granted);
      expect(fake.requests, 1);
    });

    test('izin diminta lalu ditolak menjadi denied', () async {
      useFake(
        _FakeGeolocator(
          permission: LocationPermission.denied,
          afterRequest: LocationPermission.denied,
        ),
      );

      expect(await service.requestAccess(), LocationStatus.denied);
    });

    test('ditolak permanen tidak diminta lagi', () async {
      final fake = useFake(
        _FakeGeolocator(permission: LocationPermission.deniedForever),
      );

      expect(await service.requestAccess(), LocationStatus.deniedForever);
      expect(fake.requests, 0);
    });
  });

  group('currentPosition', () {
    test('mengembalikan LatLng dari GPS', () async {
      useFake(
        _FakeGeolocator(
          position: Position(
            latitude: -8.1167,
            longitude: 115.0883,
            timestamp: DateTime(2026, 12, 14),
            accuracy: 5,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          ),
        ),
      );

      expect(await service.currentPosition(), const LatLng(-8.1167, 115.0883));
    });

    test('gagal mengambil posisi menjadi null', () async {
      useFake(_FakeGeolocator());

      expect(await service.currentPosition(), isNull);
    });
  });
}
