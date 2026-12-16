import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/utils/haversine.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/models/farmer_store.dart';
import 'package:nyayur/features/catalog/providers/farmer_store_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';

class _FakeCatalogRepository extends Fake implements CatalogRepository {
  _FakeCatalogRepository({this.onFetchStore});

  final Future<FarmerStore?> Function(String farmerId)? onFetchStore;
  final List<String> fetchedFarmerIds = [];

  @override
  Future<FarmerStore?> fetchFarmerStore(String farmerId) async {
    fetchedFarmerIds.add(farmerId);
    if (onFetchStore != null) {
      return onFetchStore!(farmerId);
    }
    return null;
  }

  @override
  String? productPhotoUrl(String path) =>
      path.trim().isEmpty ? null : 'https://cdn.contoh.id/product-photos/$path';

  @override
  String? avatarUrl(String? path) => (path == null || path.trim().isEmpty)
      ? null
      : 'https://cdn.contoh.id/avatars/$path';
}

class _FakeLocationService implements LocationService {
  _FakeLocationService({this.position = const LatLng(-8.112, 115.088)});

  LatLng? position;

  @override
  Future<LocationStatus> requestAccess() async =>
      position == null ? LocationStatus.denied : LocationStatus.granted;

  @override
  Future<LatLng?> currentPosition() async => position;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppSettings() async => true;
}

CatalogProduct _makeProduct({
  required String id,
  required String name,
  int stock = 10,
  List<String> photoPaths = const ['seed/bayam.jpg'],
}) {
  return CatalogProduct(
    id: id,
    farmerId: 'farmer-1',
    farmerName: 'Made Sutama',
    farmerAvatarPath: 'farmer-1/avatar.jpg',
    farmerLat: -8.130,
    farmerLng: 115.100,
    name: name,
    price: 3000,
    unit: ProductUnit.ikat,
    unitNote: '±250 g',
    stock: stock,
    photoPaths: photoPaths,
    createdAt: DateTime.utc(2026, 12, 13),
  );
}

FarmerStore _makeStore({
  String id = 'farmer-1',
  String fullName = 'Made Sutama',
  String? avatarPath = 'farmer-1/avatar.jpg',
  String? bio = 'Sayur segar langsung dari kebun.',
  double lat = -8.130,
  double lng = 115.100,
  List<CatalogProduct>? products,
}) {
  return FarmerStore(
    id: id,
    fullName: fullName,
    phone: '081234567801',
    avatarPath: avatarPath,
    bio: bio,
    lat: lat,
    lng: lng,
    landmark: 'Kebun sayur di samping balai banjar',
    openingHours: 'Setiap hari 07.00–17.00',
    products:
        products ??
        [
          _makeProduct(
            id: 'prod-1',
            name: 'Bayam Hijau',
            stock: 15,
            photoPaths: const ['seed/bayam.jpg', 'seed/bayam-2.jpg'],
          ),
          _makeProduct(
            id: 'prod-2',
            name: 'Cabai Rawit',
            stock: 0,
            photoPaths: const [],
          ),
        ],
  );
}

void main() {
  test(
    'load memuat profil toko, produk, URL foto, dan menghitung jarak Haversine',
    () async {
      const buyerPos = LatLng(-8.112, 115.088);
      final store = _makeStore();
      final repo = _FakeCatalogRepository(onFetchStore: (_) async => store);
      final provider = FarmerStoreProvider(
        catalogRepository: repo,
        locationService: _FakeLocationService(position: buyerPos),
      );

      final loadFuture = provider.load('farmer-1');
      expect(provider.isLoading, isTrue);
      await loadFuture;

      expect(repo.fetchedFarmerIds, ['farmer-1']);
      expect(provider.farmerId, 'farmer-1');
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(provider.isNotFound, isFalse);
      expect(provider.store, same(store));
      expect(provider.products, hasLength(2));
      expect(provider.products.last.stock, 0);
      expect(
        provider.avatarUrl,
        'https://cdn.contoh.id/avatars/farmer-1/avatar.jpg',
      );
      expect(
        provider.productPhotoUrl('prod-1'),
        'https://cdn.contoh.id/product-photos/seed/bayam.jpg',
      );
      expect(provider.productPhotoUrl('prod-2'), isNull);
      expect(
        provider.distanceKm,
        closeTo(
          haversineKm(
            buyerPos.latitude,
            buyerPos.longitude,
            store.lat,
            store.lng,
          ),
          1e-9,
        ),
      );
    },
  );

  test(
    'load tetap berhasil dengan distanceKm null saat GPS tidak tersedia',
    () async {
      final provider = FarmerStoreProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchStore: (_) async => _makeStore(avatarPath: null),
        ),
        locationService: _FakeLocationService(position: null),
      );

      await provider.load('farmer-1');

      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(provider.isNotFound, isFalse);
      expect(provider.store, isNotNull);
      expect(provider.distanceKm, isNull);
      expect(provider.avatarUrl, isNull);
    },
  );

  test('load menandai isNotFound saat toko petani tidak ditemukan', () async {
    final provider = FarmerStoreProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchStore: (_) async => null,
      ),
      locationService: _FakeLocationService(),
    );

    await provider.load('missing-farmer');

    expect(provider.isLoading, isFalse);
    expect(provider.isNotFound, isTrue);
    expect(provider.store, isNull);
    expect(provider.products, isEmpty);
    expect(provider.error, isNull);
  });

  test(
    'load menangkap error koneksi dan retry memuat ulang hingga berhasil',
    () async {
      var shouldFail = true;
      final repo = _FakeCatalogRepository(
        onFetchStore: (_) async {
          if (shouldFail) throw const SocketException('offline');
          return _makeStore();
        },
      );
      final provider = FarmerStoreProvider(
        catalogRepository: repo,
        locationService: _FakeLocationService(),
      );

      await provider.load('farmer-1');
      expect(provider.isLoading, isFalse);
      expect(provider.error, isA<SocketException>());
      expect(provider.isNotFound, isFalse);
      expect(provider.store, isNull);

      shouldFail = false;
      await provider.retry();

      expect(repo.fetchedFarmerIds, ['farmer-1', 'farmer-1']);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(provider.store?.fullName, 'Made Sutama');
    },
  );

  test(
    'refresh memperbarui data toko serta jarak dan aman dipanggil sebelum load',
    () async {
      var version = 1;
      final refreshCompleter = Completer<FarmerStore?>();
      final repo = _FakeCatalogRepository(
        onFetchStore: (_) {
          if (version == 1) {
            return Future.value(
              _makeStore(
                products: [
                  _makeProduct(id: 'prod-1', name: 'Bayam', stock: 10),
                ],
              ),
            );
          }
          return refreshCompleter.future;
        },
      );
      final locationService = _FakeLocationService(
        position: const LatLng(-8.112, 115.088),
      );
      final provider = FarmerStoreProvider(
        catalogRepository: repo,
        locationService: locationService,
      );

      // Dipanggil sebelum load() tidak memanggil repository.
      await provider.refresh();
      await provider.retry();
      expect(repo.fetchedFarmerIds, isEmpty);

      await provider.load('farmer-1');
      expect(provider.products.single.stock, 10);

      version = 2;
      locationService.position = null;
      final refreshFuture = provider.refresh();
      // Selama pull-to-refresh berjalan, data toko sebelumnya tetap ada.
      expect(provider.isLoading, isTrue);
      expect(provider.store, isNotNull);

      refreshCompleter.complete(
        _makeStore(
          products: [_makeProduct(id: 'prod-1', name: 'Bayam', stock: 0)],
        ),
      );
      await refreshFuture;

      expect(provider.isLoading, isFalse);
      expect(provider.products.single.stock, 0);
      expect(provider.distanceKm, isNull);
    },
  );

  test('guard versi mengabaikan respons lama yang selesai setelah permintaan terbaru', () async {
    final firstCompleter = Completer<FarmerStore?>();
    final secondCompleter = Completer<FarmerStore?>();
    var call = 0;

    final provider = FarmerStoreProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchStore: (id) {
          call++;
          return call == 1 ? firstCompleter.future : secondCompleter.future;
        },
      ),
      locationService: _FakeLocationService(),
    );

    final firstLoad = provider.load('farmer-1');
    final secondLoad = provider.load('farmer-2');

    secondCompleter.complete(_makeStore(id: 'farmer-2', fullName: 'Ketut Ayu'));
    await secondLoad;

    expect(provider.store?.id, 'farmer-2');
    expect(provider.store?.fullName, 'Ketut Ayu');

    // Respons lama selesai belakangan (bahkan gagal) tidak menimpa data terbaru.
    firstCompleter.completeError(const SocketException('stale failure'));
    await firstLoad;

    expect(provider.error, isNull);
    expect(provider.store?.id, 'farmer-2');
    expect(provider.store?.fullName, 'Ketut Ayu');
  });

  test('dispose saat permintaan masih berjalan tidak memicu error', () async {
    final completer = Completer<FarmerStore?>();
    final provider = FarmerStoreProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchStore: (_) => completer.future,
      ),
      locationService: _FakeLocationService(),
    );

    final future = provider.load('farmer-1');
    provider.dispose();

    completer.complete(_makeStore());
    await future;
  });
}
