import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/features/farmer_products/models/pickup_location.dart';
import 'package:nyayur/features/farmer_products/providers/pickup_location_provider.dart';

import '../fakes/fake_location_service.dart';
import '../fakes/fake_pickup_location_repository.dart';

void main() {
  late FakePickupLocationRepository repo;
  late FakeLocationService locationService;
  late PickupLocationProvider provider;

  setUp(() {
    repo = FakePickupLocationRepository();
    locationService = FakeLocationService();
    provider = PickupLocationProvider(repo, locationService);
  });

  test('posisi awal memakai lokasi tersimpan jika sudah ada', () async {
    repo.stored = const PickupLocation(
      farmerId: 'farmer-1',
      lat: -8.2,
      lng: 115.1,
      landmark: 'Depan balai desa',
      openingHours: '07.00–17.00',
    );
    locationService.status = LocationStatus.denied;

    await provider.load('farmer-1');

    expect(provider.pin, const LatLng(-8.2, 115.1));
    expect(provider.initialCenter, const LatLng(-8.2, 115.1));
    expect(provider.initialZoom, PickupLocationProvider.localZoom);
    expect(provider.landmark, 'Depan balai desa');
    expect(provider.openingHours, '07.00–17.00');
    expect(provider.hasUnsavedChanges, isFalse);
  });

  test('posisi awal memakai GPS jika lokasi tersimpan belum ada', () async {
    locationService.position = const LatLng(-8.112, 115.088);

    await provider.load('farmer-1');

    expect(provider.pin, const LatLng(-8.112, 115.088));
    expect(provider.initialCenter, const LatLng(-8.112, 115.088));
    expect(provider.initialZoom, PickupLocationProvider.localZoom);
    expect(provider.hasUnsavedChanges, isTrue);
  });

  test('posisi awal ke seluruh Indonesia jika GPS ditolak atau mati', () async {
    locationService.status = LocationStatus.denied;

    await provider.load('farmer-1');

    expect(provider.pin, isNull);
    expect(provider.initialCenter, PickupLocationProvider.indonesiaCenter);
    expect(provider.initialZoom, PickupLocationProvider.indonesiaZoom);
    expect(provider.hasUnsavedChanges, isFalse);
  });

  test('draf tidak hilang saat load dipanggil ulang untuk petani yang sama', () async {
    locationService.status = LocationStatus.denied;
    await provider.load('farmer-1');

    const draftPin = LatLng(-8.15, 115.09);
    provider.setPin(draftPin);
    provider.setLandmark('Sebelah masjid');
    provider.setOpeningHours('08.00–16.00');

    await provider.load('farmer-1');

    expect(repo.fetchCount, 1);
    expect(provider.pin, draftPin);
    expect(provider.landmark, 'Sebelah masjid');
    expect(provider.openingHours, '08.00–16.00');
    expect(provider.hasUnsavedChanges, isTrue);
  });

  test('draf di-reset ketika farmerId berganti', () async {
    locationService.status = LocationStatus.denied;
    await provider.load('farmer-1');
    provider.setLandmark('Draf petani 1');

    await provider.load('farmer-2');

    expect(repo.fetchCount, 2);
    expect(provider.landmark, isEmpty);
    expect(provider.pin, isNull);
  });

  test('moveToMyLocation memindahkan pin jika izin diberikan', () async {
    locationService.status = LocationStatus.denied;
    await provider.load('farmer-1');

    locationService.status = LocationStatus.granted;
    locationService.position = const LatLng(-8.12, 115.10);
    final (status, pos) = await provider.moveToMyLocation();

    expect(status, LocationStatus.granted);
    expect(pos, const LatLng(-8.12, 115.10));
    expect(provider.pin, const LatLng(-8.12, 115.10));
  });

  test('save berhasil menyimpan data yang di-trim dan menghapus status perubahan', () async {
    locationService.status = LocationStatus.denied;
    await provider.load('farmer-1');
    provider.setPin(const LatLng(-8.112, 115.088));
    provider.setLandmark('  Depan pasar  ');
    provider.setOpeningHours('  07.00–17.00  ');

    final error = await provider.save('farmer-1');

    expect(error, isNull);
    expect(repo.saveCount, 1);
    expect(repo.stored?.landmark, 'Depan pasar');
    expect(repo.stored?.openingHours, '07.00–17.00');
    expect(provider.hasUnsavedChanges, isFalse);
  });

  test('gagal muat menyimpan error dan gagal simpan mempertahankan draf', () async {
    repo.fetchError = const SocketException('offline');
    await provider.load('farmer-1');
    expect(provider.error, isA<SocketException>());

    repo.fetchError = null;
    locationService.status = LocationStatus.denied;
    await provider.load('farmer-1', force: true);
    provider.setPin(const LatLng(-8.112, 115.088));
    provider.setLandmark('Depan pasar');
    provider.setOpeningHours('07.00–17.00');
    repo.saveError = const SocketException('offline');

    final error = await provider.save('farmer-1');

    expect(error, isA<SocketException>());
    expect(provider.landmark, 'Depan pasar');
    expect(provider.openingHours, '07.00–17.00');
    expect(provider.hasUnsavedChanges, isTrue);
  });
}
