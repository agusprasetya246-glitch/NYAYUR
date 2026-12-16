import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/category.dart';
import 'package:nyayur/core/data/category_repository.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/providers/catalog_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';

class _CatalogCall {
  const _CatalogCall({
    this.lat,
    this.lng,
    this.search,
    this.categoryId,
    required this.limit,
    required this.offset,
  });

  final double? lat;
  final double? lng;
  final String? search;
  final int? categoryId;
  final int limit;
  final int offset;
}

class _FakeCatalogRepository extends Fake implements CatalogRepository {
  _FakeCatalogRepository({this.onFetch});

  final Future<List<CatalogProduct>> Function(_CatalogCall call)? onFetch;
  final List<_CatalogCall> calls = [];

  @override
  Future<List<CatalogProduct>> fetchCatalog({
    double? lat,
    double? lng,
    String? search,
    int? categoryId,
    int limit = 20,
    int offset = 0,
  }) async {
    final call = _CatalogCall(
      lat: lat,
      lng: lng,
      search: search,
      categoryId: categoryId,
      limit: limit,
      offset: offset,
    );
    calls.add(call);
    if (onFetch != null) {
      return onFetch!(call);
    }
    return const [];
  }
}

class _FakeCategoryRepository implements CategoryRepository {
  final List<Category> categories = const [
    Category(id: 1, name: 'Sayur Daun'),
    Category(id: 2, name: 'Sayur Buah'),
  ];

  @override
  Future<List<Category>> fetchAll() async => categories;
}

class _FakeLocationService implements LocationService {
  _FakeLocationService({this.status = LocationStatus.granted});

  LocationStatus status;
  LatLng? position = const LatLng(-8.112, 115.088);
  int openLocationSettingsCalls = 0;
  int openAppSettingsCalls = 0;

  @override
  Future<LocationStatus> requestAccess() async => status;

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

CatalogProduct _makeProduct(int index, {String? name}) {
  return CatalogProduct(
    id: 'prod-$index',
    farmerId: 'farmer-1',
    farmerName: 'Made Sutama',
    farmerLat: -8.112,
    farmerLng: 115.088,
    name: name ?? 'Sayur $index',
    price: 3000,
    unit: ProductUnit.ikat,
    stock: 10,
    photoPaths: const ['seed/bayam.jpg'],
    createdAt: DateTime.utc(2026, 12, 13),
    distanceKm: 1.2,
  );
}

void main() {
  test('initialize memuat kategori dan katalog dengan koordinat GPS', () async {
    final catalogRepo = _FakeCatalogRepository(
      onFetch: (_) async => [_makeProduct(1)],
    );
    final provider = CatalogProvider(
      catalogRepository: catalogRepo,
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    await provider.initialize();

    expect(provider.isLoading, isFalse);
    expect(provider.error, isNull);
    expect(provider.showLocationBanner, isFalse);
    expect(provider.categories, hasLength(2));
    expect(provider.products, hasLength(1));
    expect(catalogRepo.calls.single.lat, -8.112);
    expect(catalogRepo.calls.single.lng, 115.088);
    expect(catalogRepo.calls.single.limit, 20);
    expect(catalogRepo.calls.single.offset, 0);
  });

  test('GPS ditolak memakai lat/lng null, menampilkan banner, dan aksi sesuai status', () async {
    final catalogRepo = _FakeCatalogRepository(
      onFetch: (_) async => [_makeProduct(1)],
    );
    final locationService = _FakeLocationService(status: LocationStatus.denied);
    final provider = CatalogProvider(
      catalogRepository: catalogRepo,
      categoryRepository: _FakeCategoryRepository(),
      locationService: locationService,
    );

    await provider.initialize();

    expect(provider.showLocationBanner, isTrue);
    expect(catalogRepo.calls.single.lat, isNull);
    expect(catalogRepo.calls.single.lng, isNull);

    // Saat izin akhirnya diberikan lewat banner, posisi diambil dan katalog dimuat ulang.
    locationService.status = LocationStatus.granted;
    await provider.requestLocationOrOpenSettings();
    expect(provider.showLocationBanner, isFalse);
    expect(catalogRepo.calls.last.lat, -8.112);
    expect(catalogRepo.calls.last.lng, 115.088);

    // Status serviceDisabled dan deniedForever membuka pengaturan masing-masing.
    locationService.status = LocationStatus.serviceDisabled;
    await provider.refresh();
    await provider.requestLocationOrOpenSettings();
    expect(locationService.openLocationSettingsCalls, 1);

    locationService.status = LocationStatus.deniedForever;
    await provider.refresh();
    await provider.requestLocationOrOpenSettings();
    expect(locationService.openAppSettingsCalls, 1);
  });

  test('onSearchChanged memakai debounce tepat 400 ms', () async {
    final catalogRepo = _FakeCatalogRepository(
      onFetch: (call) async => [_makeProduct(1, name: call.search ?? 'all')],
    );
    final provider = CatalogProvider(
      catalogRepository: catalogRepo,
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    provider.onSearchChanged('b');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    provider.onSearchChanged('bay');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(catalogRepo.calls, isEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(catalogRepo.calls, hasLength(1));
    expect(catalogRepo.calls.single.search, 'bay');
    expect(provider.products.single.name, 'bay');

    provider.dispose();
  });

  test(
    'respons pencarian lama tidak menimpa hasil permintaan terbaru',
    () async {
      final firstCompleter = Completer<List<CatalogProduct>>();
      final secondCompleter = Completer<List<CatalogProduct>>();
      var callCount = 0;

      final catalogRepo = _FakeCatalogRepository(
        onFetch: (_) {
          callCount++;
          return callCount == 1
              ? firstCompleter.future
              : secondCompleter.future;
        },
      );
      final provider = CatalogProvider(
        catalogRepository: catalogRepo,
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );

      provider.onSearchChanged('bayam');
      await Future<void>.delayed(const Duration(milliseconds: 420));

      final categoryFuture = provider.selectCategory(2);

      secondCompleter.complete([_makeProduct(2, name: 'Tomat Terbaru')]);
      await categoryFuture;

      firstCompleter.complete([_makeProduct(1, name: 'Bayam Lama')]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.products.single.name, 'Tomat Terbaru');
      expect(provider.selectedCategoryId, 2);
    },
  );

  test('filter kategori dan clearFilters bekerja dengan benar', () async {
    final catalogRepo = _FakeCatalogRepository(onFetch: (_) async => const []);
    final provider = CatalogProvider(
      catalogRepository: catalogRepo,
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    await provider.selectCategory(3);
    expect(provider.selectedCategoryId, 3);
    expect(catalogRepo.calls.last.categoryId, 3);

    provider.onSearchChanged('wortel');
    await provider.clearFilters();

    expect(provider.searchQuery, '');
    expect(provider.selectedCategoryId, isNull);
    expect(catalogRepo.calls.last.search, '');
    expect(catalogRepo.calls.last.categoryId, isNull);

    // Pastikan timer debounce yang dibatalkan oleh clearFilters tidak menembak ulang.
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(catalogRepo.calls, hasLength(2));
  });

  test(
    'pagination loadMore memuat 20 produk lalu berhenti saat < 20',
    () async {
      final catalogRepo = _FakeCatalogRepository(
        onFetch: (call) async {
          if (call.offset == 0) {
            return List.generate(20, (i) => _makeProduct(i));
          }
          return [_makeProduct(20), _makeProduct(21)];
        },
      );
      final provider = CatalogProvider(
        catalogRepository: catalogRepo,
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );

      await provider.initialize();
      expect(provider.products, hasLength(20));
      expect(provider.hasMore, isTrue);

      await provider.loadMore();
      expect(catalogRepo.calls.last.offset, 20);
      expect(provider.products, hasLength(22));
      expect(provider.hasMore, isFalse);

      // Tidak memuat lagi saat hasMore == false.
      await provider.loadMore();
      expect(catalogRepo.calls, hasLength(2));
    },
  );

  test('refresh memuat ulang dari offset 0', () async {
    var page = 1;
    final catalogRepo = _FakeCatalogRepository(
      onFetch: (_) async => [_makeProduct(page, name: 'Batch $page')],
    );
    final provider = CatalogProvider(
      catalogRepository: catalogRepo,
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    await provider.initialize();
    expect(provider.products.single.name, 'Batch 1');

    page = 2;
    await provider.refresh();
    expect(catalogRepo.calls.last.offset, 0);
    expect(provider.products.single.name, 'Batch 2');
  });

  test(
    'error koneksi disimpan di state provider dan dibersihkan saat retry',
    () async {
      var shouldFail = true;
      final catalogRepo = _FakeCatalogRepository(
        onFetch: (_) async {
          if (shouldFail) throw const SocketException('offline');
          return [_makeProduct(1)];
        },
      );
      final provider = CatalogProvider(
        catalogRepository: catalogRepo,
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );

      await provider.initialize();
      expect(provider.isLoading, isFalse);
      expect(provider.error, isA<SocketException>());
      expect(provider.products, isEmpty);

      shouldFail = false;
      await provider.refresh();
      expect(provider.error, isNull);
      expect(provider.products, hasLength(1));
    },
  );

  test('dispose membatalkan timer debounce yang tertunda', () async {
    final catalogRepo = _FakeCatalogRepository();
    final provider = CatalogProvider(
      catalogRepository: catalogRepo,
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    provider.onSearchChanged('kangkung');
    provider.dispose();

    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(catalogRepo.calls, isEmpty);
  });

  test(
    'refresh mereset isLoadingMore bila loadMore sebelumnya tertunda',
    () async {
      final loadMoreCompleter = Completer<List<CatalogProduct>>();
      var callCount = 0;

      final catalogRepo = _FakeCatalogRepository(
        onFetch: (call) {
          callCount++;
          if (callCount == 1) {
            return Future.value(List.generate(20, (i) => _makeProduct(i)));
          }
          if (callCount == 2) {
            return loadMoreCompleter.future;
          }
          return Future.value([_makeProduct(99, name: 'Terbaru')]);
        },
      );
      final provider = CatalogProvider(
        catalogRepository: catalogRepo,
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );

      await provider.initialize();
      final loadMoreFuture = provider.loadMore();
      expect(provider.isLoadingMore, isTrue);

      await provider.refresh();
      expect(provider.isLoadingMore, isFalse);
      expect(provider.products.single.name, 'Terbaru');

      loadMoreCompleter.complete([_makeProduct(20, name: 'Lama')]);
      await loadMoreFuture;
      expect(provider.isLoadingMore, isFalse);
      expect(provider.products.single.name, 'Terbaru');
    },
  );
}
