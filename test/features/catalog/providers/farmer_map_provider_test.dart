import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/features/catalog/models/farmer_map_pin.dart';
import 'package:nyayur/features/catalog/providers/farmer_map_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';

typedef _MapCall = ({double? lat, double? lng});

class _FakeCatalogRepository extends Fake implements CatalogRepository {
  _FakeCatalogRepository({this.onFetchMap});

  final Future<List<FarmerMapPin>> Function(_MapCall call)? onFetchMap;
  final List<_MapCall> calls = [];

  @override
  Future<List<FarmerMapPin>> fetchFarmerMap({double? lat, double? lng}) async {
    final call = (lat: lat, lng: lng);
    calls.add(call);
    if (onFetchMap != null) {
      return onFetchMap!(call);
    }
    return const [];
  }

  @override
  String? avatarUrl(String? path) => (path == null || path.trim().isEmpty)
      ? null
      : 'https://cdn.contoh.id/avatars/$path';
}

class _FakeLocationService implements LocationService {
  _FakeLocationService({
    this.status = LocationStatus.granted,
    this.position = const LatLng(-8.112, 115.088),
  });

  LocationStatus status;
  LatLng? position;
  Completer<LocationStatus>? accessGate;
  int openLocationSettingsCalls = 0;
  int openAppSettingsCalls = 0;

  @override
  Future<LocationStatus> requestAccess() async {
    if (accessGate != null) {
      return accessGate!.future;
    }
    return status;
  }

  @override
  Future<LatLng?> currentPosition() async => position;

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }
}

FarmerMapPin _makePin({
  String farmerId = 'farmer-1',
  String farmerName = 'Made Sutama',
  String? avatarPath = 'farmer-1/avatar.jpg',
  double lat = -8.120,
  double lng = 115.088,
  int productCount = 3,
  double? distanceKm = 0.9,
}) {
  return FarmerMapPin(
    farmerId: farmerId,
    farmerName: farmerName,
    farmerAvatarPath: avatarPath,
    farmerLat: lat,
    farmerLng: lng,
    productCount: productCount,
    distanceKm: distanceKm,
  );
}

void main() {
  test('load dengan GPS aktif mengirim lat/lng, menyimpan posisi pembeli, dan menyiapkan avatarUrl', () async {
    const buyerPos = LatLng(-8.112, 115.088);
    final pin1 = _makePin();
    final pin2 = _makePin(
      farmerId: 'farmer-2',
      farmerName: 'Ketut Ayu',
      avatarPath: null,
      productCount: 2,
      distanceKm: 2.4,
    );
    final repo = _FakeCatalogRepository(onFetchMap: (_) async => [pin1, pin2]);
    final provider = FarmerMapProvider(
      catalogRepository: repo,
      locationService: _FakeLocationService(
        status: LocationStatus.granted,
        position: buyerPos,
      ),
    );

    final future = provider.load();
    expect(provider.isLoading, isTrue);
    await future;

    expect(provider.isLoading, isFalse);
    expect(provider.error, isNull);
    expect(provider.locationStatus, LocationStatus.granted);
    expect(provider.showLocationBanner, isFalse);
    expect(provider.buyerPosition, buyerPos);
    expect(repo.calls.single, (lat: -8.112, lng: 115.088));
    expect(provider.pins, [pin1, pin2]);
    expect(
      provider.avatarUrl('farmer-1'),
      'https://cdn.contoh.id/avatars/farmer-1/avatar.jpg',
    );
    expect(provider.avatarUrl('farmer-2'), isNull);
  });

  test('GPS ditolak atau tidak tersedia tetap memuat seluruh pin dengan lat/lng null dan menangani aksi banner LK-06', () async {
    final repo = _FakeCatalogRepository(
      onFetchMap: (call) async => [
        _makePin(distanceKm: call.lat == null ? null : 0.9),
      ],
    );
    final locationService = _FakeLocationService(
      status: LocationStatus.denied,
      position: const LatLng(-8.112, 115.088),
    );
    final provider = FarmerMapProvider(
      catalogRepository: repo,
      locationService: locationService,
    );

    await provider.load();

    expect(provider.showLocationBanner, isTrue);
    expect(provider.buyerPosition, isNull);
    expect(repo.calls.single, (lat: null, lng: null));
    expect(provider.pins.single.distanceKm, isNull);

    // Mengizinkan lewat banner memuat ulang pin dengan koordinat GPS.
    locationService.status = LocationStatus.granted;
    await provider.requestLocationOrOpenSettings();
    expect(provider.showLocationBanner, isFalse);
    expect(provider.buyerPosition, const LatLng(-8.112, 115.088));
    expect(repo.calls.last, (lat: -8.112, lng: 115.088));
    expect(provider.pins.single.distanceKm, 0.9);

    // Status serviceDisabled membuka pengaturan lokasi perangkat.
    locationService.status = LocationStatus.serviceDisabled;
    await provider.refresh();
    expect(provider.showLocationBanner, isTrue);
    await provider.requestLocationOrOpenSettings();
    expect(locationService.openLocationSettingsCalls, 1);

    // Status deniedForever membuka pengaturan aplikasi.
    locationService.status = LocationStatus.deniedForever;
    await provider.refresh();
    expect(provider.showLocationBanner, isTrue);
    await provider.requestLocationOrOpenSettings();
    expect(locationService.openAppSettingsCalls, 1);

    // Izin granted tetapi sinyal GPS null tetap mengirim lat/lng null.
    locationService.status = LocationStatus.granted;
    locationService.position = null;
    await provider.refresh();
    expect(provider.buyerPosition, isNull);
    expect(repo.calls.last, (lat: null, lng: null));
  });

  test('selectPin, clearSelectedPin, dan sinkronisasi selectedPin saat refresh bekerja dengan benar', () async {
    var includeFirstFarmer = true;
    var productCount = 3;
    final repo = _FakeCatalogRepository(
      onFetchMap: (_) async => [
        if (includeFirstFarmer)
          _makePin(farmerId: 'farmer-1', productCount: productCount),
        _makePin(farmerId: 'farmer-2', farmerName: 'Ketut Ayu'),
      ],
    );
    final provider = FarmerMapProvider(
      catalogRepository: repo,
      locationService: _FakeLocationService(),
    );

    await provider.load();
    expect(provider.selectedPin, isNull);
    expect(provider.selectedPinAvatarUrl, isNull);

    provider.selectPin(provider.pins.first);
    expect(provider.selectedPin?.farmerId, 'farmer-1');
    expect(
      provider.selectedPinAvatarUrl,
      'https://cdn.contoh.id/avatars/farmer-1/avatar.jpg',
    );

    // Refresh memperbarui data pada pin yang sedang dipilih.
    productCount = 5;
    await provider.refresh();
    expect(provider.selectedPin?.productCount, 5);

    // Jika petani tidak lagi memiliki produk tersedia setelah refresh, pilihan ditutup.
    includeFirstFarmer = false;
    await provider.refresh();
    expect(provider.selectedPin, isNull);

    provider.selectPin(provider.pins.single);
    expect(provider.selectedPin?.farmerId, 'farmer-2');
    provider.clearSelectedPin();
    expect(provider.selectedPin, isNull);
  });

  test('moveToMyLocation mengelola isLocating, mengembalikan posisi GPS, dan menyegarkan jarak bila baru aktif', () async {
    final repo = _FakeCatalogRepository(
      onFetchMap: (call) async => [
        _makePin(distanceKm: call.lat == null ? null : 1.1),
      ],
    );
    final locationService = _FakeLocationService(
      status: LocationStatus.denied,
      position: const LatLng(-8.112, 115.088),
    );
    final provider = FarmerMapProvider(
      catalogRepository: repo,
      locationService: locationService,
    );

    await provider.load();
    expect(provider.buyerPosition, isNull);
    expect(provider.pins.single.distanceKm, isNull);

    // Saat GPS masih ditolak, mengembalikan status denied dan posisi null.
    final deniedResult = await provider.moveToMyLocation();
    expect(deniedResult, (LocationStatus.denied, null));
    expect(provider.isLocating, isFalse);

    // Saat GPS diizinkan lewat tombol Lokasi saya, posisi & jarak pin diperbarui.
    final gate = Completer<LocationStatus>();
    locationService.accessGate = gate;
    final locatingFuture = provider.moveToMyLocation();
    expect(provider.isLocating, isTrue);

    locationService.accessGate = null;
    gate.complete(LocationStatus.granted);
    final grantedResult = await locatingFuture;

    expect(provider.isLocating, isFalse);
    expect(grantedResult, (
      LocationStatus.granted,
      const LatLng(-8.112, 115.088),
    ));
    expect(provider.buyerPosition, const LatLng(-8.112, 115.088));
    expect(provider.showLocationBanner, isFalse);
    expect(provider.pins.single.distanceKm, 1.1);
  });

  test(
    'error koneksi disimpan di state provider dan dibersihkan saat retry',
    () async {
      var shouldFail = true;
      final repo = _FakeCatalogRepository(
        onFetchMap: (_) async {
          if (shouldFail) throw const SocketException('offline');
          return [_makePin()];
        },
      );
      final provider = FarmerMapProvider(
        catalogRepository: repo,
        locationService: _FakeLocationService(),
      );

      await provider.load();
      expect(provider.isLoading, isFalse);
      expect(provider.error, isA<SocketException>());
      expect(provider.pins, isEmpty);

      shouldFail = false;
      await provider.refresh();
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(provider.pins, hasLength(1));
    },
  );

  test(
    'guard versi mengabaikan respons request lama dan aman saat dispose',
    () async {
      final firstCompleter = Completer<List<FarmerMapPin>>();
      final secondCompleter = Completer<List<FarmerMapPin>>();
      final thirdCompleter = Completer<List<FarmerMapPin>>();
      var call = 0;

      final repo = _FakeCatalogRepository(
        onFetchMap: (_) {
          call++;
          return switch (call) {
            1 => firstCompleter.future,
            2 => secondCompleter.future,
            _ => thirdCompleter.future,
          };
        },
      );
      final provider = FarmerMapProvider(
        catalogRepository: repo,
        locationService: _FakeLocationService(),
      );

      final firstFuture = provider.load();
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, hasLength(1));

      final secondFuture = provider.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, hasLength(2));

      secondCompleter.complete([
        _makePin(farmerId: 'farmer-new', farmerName: 'Terbaru'),
      ]);
      await secondFuture;

      expect(provider.pins.single.farmerName, 'Terbaru');

      // Request lama yang selesai belakangan (bahkan gagal) diabaikan.
      firstCompleter.completeError(const SocketException('stale'));
      await firstFuture;

      expect(provider.error, isNull);
      expect(provider.pins.single.farmerName, 'Terbaru');

      // Dispose saat request ketiga masih berjalan tidak memicu error.
      final thirdFuture = provider.refresh();
      await Future<void>.delayed(Duration.zero);
      provider.dispose();
      thirdCompleter.complete([_makePin(farmerName: 'Setelah Dispose')]);
      await thirdFuture;
    },
  );
}
