import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/category.dart';
import 'package:nyayur/core/data/category_repository.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/product_card.dart';
import 'package:nyayur/core/widgets/skeleton_grid.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/providers/catalog_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';
import 'package:nyayur/features/catalog/screens/catalog_home_screen.dart';
import 'package:provider/provider.dart';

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
    Category(id: 3, name: 'Umbi-umbian'),
    Category(id: 4, name: 'Bumbu & Rempah'),
    Category(id: 5, name: 'Kacang & Polong'),
    Category(id: 6, name: 'Jamur'),
    Category(id: 7, name: 'Lainnya'),
  ];

  @override
  Future<List<Category>> fetchAll() async => categories;
}

class _FakeLocationService implements LocationService {
  _FakeLocationService({this.status = LocationStatus.granted});

  LocationStatus status;
  final LatLng? position = const LatLng(-8.112, 115.088);

  @override
  Future<LocationStatus> requestAccess() async => status;

  @override
  Future<LatLng?> currentPosition() async => position;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppSettings() async => true;
}

CatalogProduct _makeProduct(
  int index, {
  String? name,
  double? distanceKm = 1.2,
}) {
  return CatalogProduct(
    id: 'prod-$index',
    farmerId: 'farmer-1',
    farmerName: 'Made Sutama',
    farmerLat: -8.112,
    farmerLng: 115.088,
    name: name ?? 'Bayam Hijau $index',
    price: 3000,
    unit: ProductUnit.ikat,
    stock: 10,
    photoPaths: const ['seed/bayam.jpg'],
    createdAt: DateTime.utc(2026, 12, 13),
    distanceKm: distanceKm,
  );
}

Widget _buildScreen(CatalogProvider provider) {
  return ChangeNotifierProvider<CatalogProvider>.value(
    value: provider,
    child: MaterialApp(theme: AppTheme.light, home: const CatalogHomeScreen()),
  );
}

void main() {
  testWidgets('menampilkan SkeletonGrid saat kondisi memuat', (tester) async {
    final completer = Completer<List<CatalogProduct>>();
    final provider = CatalogProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetch: (_) => completer.future,
      ),
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    await tester.pumpWidget(_buildScreen(provider));
    await tester.pump();
    await tester.pump();

    expect(find.byType(SkeletonGrid), findsOneWidget);

    completer.complete(const []);
    await tester.pump();
  });

  testWidgets('menampilkan chip Semua, 7 kategori, dan grid ProductCard', (
    tester,
  ) async {
    final provider = CatalogProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetch: (_) async => [_makeProduct(1, name: 'Bayam Hijau')],
      ),
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    await tester.pumpWidget(_buildScreen(provider));
    await tester.pump();
    await tester.pump();

    expect(find.widgetWithText(ChoiceChip, 'Semua'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Sayur Daun'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.widgetWithText(ChoiceChip, 'Lainnya'),
      200,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.widgetWithText(ChoiceChip, 'Lainnya'), findsOneWidget);
    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.text('Bayam Hijau'), findsOneWidget);
    expect(find.text('Made Sutama'), findsOneWidget);
    expect(find.textContaining('1,2 km'), findsOneWidget);
  });

  testWidgets('grid ProductCard responsif 2, 3, dan 4 kolom', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    final provider = CatalogProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetch: (_) async => List.generate(4, (i) => _makeProduct(i)),
      ),
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    for (final (width, expectedColumns) in const [
      (360.0, 2),
      (700.0, 3),
      (900.0, 4),
    ]) {
      tester.view.physicalSize = Size(width, 640);
      await tester.pumpWidget(_buildScreen(provider));
      await tester.pump();
      await tester.pump();

      final sliverGrid = tester.widget<SliverGrid>(find.byType(SliverGrid));
      final delegate =
          sliverGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, expectedColumns);
    }
  });

  testWidgets('menampilkan pesan kosong saat belum ada produk', (tester) async {
    final provider = CatalogProvider(
      catalogRepository: _FakeCatalogRepository(),
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    await tester.pumpWidget(_buildScreen(provider));
    await tester.pump();
    await tester.pump();

    expect(find.text('Belum ada sayur yang tersedia'), findsOneWidget);
  });

  testWidgets(
    'pencarian debounce 400 ms dan hasil pencarian kosong dengan tombol hapus',
    (tester) async {
      final catalogRepo = _FakeCatalogRepository(
        onFetch: (call) async {
          if (call.search == 'bayam') return const [];
          return [_makeProduct(1, name: 'Tomat Merah')];
        },
      );
      final provider = CatalogProvider(
        catalogRepository: catalogRepo,
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );

      await tester.pumpWidget(_buildScreen(provider));
      await tester.pump();
      await tester.pump();

      expect(catalogRepo.calls, hasLength(1));

      await tester.enterText(find.byType(TextField), 'bayam');
      await tester.pump(const Duration(milliseconds: 200));
      expect(catalogRepo.calls, hasLength(1));

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();

      expect(catalogRepo.calls, hasLength(2));
      expect(catalogRepo.calls.last.search, 'bayam');
      expect(find.text("Tidak ada hasil untuk 'bayam'"), findsOneWidget);
      expect(find.text('Hapus pencarian dan filter'), findsOneWidget);

      await tester.tap(find.text('Hapus pencarian dan filter'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Tomat Merah'), findsOneWidget);
      expect(provider.searchQuery, isEmpty);
    },
  );

  testWidgets('filter kategori mengirim categoryId ke provider', (
    tester,
  ) async {
    final catalogRepo = _FakeCatalogRepository(
      onFetch: (_) async => [_makeProduct(1)],
    );
    final provider = CatalogProvider(
      catalogRepository: catalogRepo,
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    await tester.pumpWidget(_buildScreen(provider));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Sayur Daun'));
    await tester.pump();
    await tester.pump();

    expect(catalogRepo.calls.last.categoryId, 1);
  });

  testWidgets(
    'gagal koneksi menampilkan ErrorView dan Coba lagi memuat ulang',
    (tester) async {
      var shouldFail = true;
      final provider = CatalogProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetch: (_) async {
            if (shouldFail) throw const SocketException('offline');
            return [_makeProduct(1, name: 'Wortel Segar')];
          },
        ),
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );

      await tester.pumpWidget(_buildScreen(provider));
      await tester.pump();
      await tester.pump();

      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Wortel Segar'), findsOneWidget);
    },
  );

  testWidgets(
    'refresh gagal dengan SocketException setelah data tampil memunculkan ErrorView lalu Coba lagi memulihkan data',
    (tester) async {
      var shouldFail = false;
      var batch = 1;
      final provider = CatalogProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetch: (_) async {
            if (shouldFail) throw const SocketException('offline');
            return [_makeProduct(batch, name: 'Bayam Segar $batch')];
          },
        ),
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );

      await tester.pumpWidget(_buildScreen(provider));
      await tester.pump();
      await tester.pump();

      expect(find.text('Bayam Segar 1'), findsOneWidget);
      expect(find.byType(ErrorView), findsNothing);

      shouldFail = true;
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Bayam Segar 1'), findsNothing);

      shouldFail = false;
      batch = 2;
      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ErrorView), findsNothing);
      expect(find.text('Bayam Segar 2'), findsOneWidget);
    },
  );

  testWidgets(
    'pencarian dan pergantian kategori yang gagal menampilkan ErrorView dan Coba lagi memulihkan data',
    (tester) async {
      var shouldFail = false;
      final provider = CatalogProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetch: (call) async {
            if (shouldFail) throw const SocketException('offline');
            if (call.categoryId == 1) {
              return [_makeProduct(3, name: 'Sawi Hijau')];
            }
            if (call.search == 'tomat') {
              return [_makeProduct(2, name: 'Tomat Segar')];
            }
            return [_makeProduct(1, name: 'Bayam Hijau')];
          },
        ),
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );

      await tester.pumpWidget(_buildScreen(provider));
      await tester.pump();
      await tester.pump();

      expect(find.text('Bayam Hijau'), findsOneWidget);

      // Pencarian gagal saat offline.
      shouldFail = true;
      await tester.enterText(find.byType(TextField), 'tomat');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
      expect(find.text('Bayam Hijau'), findsNothing);

      shouldFail = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ErrorView), findsNothing);
      expect(find.text('Tomat Segar'), findsOneWidget);

      // Pergantian kategori gagal saat offline.
      shouldFail = true;
      await tester.tap(find.widgetWithText(ChoiceChip, 'Sayur Daun'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
      expect(find.text('Tomat Segar'), findsNothing);

      shouldFail = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ErrorView), findsNothing);
      expect(find.text('Sawi Hijau'), findsOneWidget);
    },
  );

  testWidgets(
    'banner GPS tampil saat izin ditolak dan tombol Izinkan memulihkan lokasi',
    (tester) async {
      final locationService = _FakeLocationService(
        status: LocationStatus.denied,
      );
      final provider = CatalogProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetch: (call) async => [
            _makeProduct(
              1,
              name: 'Kangkung',
              distanceKm: call.lat == null ? null : 0.8,
            ),
          ],
        ),
        categoryRepository: _FakeCategoryRepository(),
        locationService: locationService,
      );

      await tester.pumpWidget(_buildScreen(provider));
      await tester.pump();
      await tester.pump();

      expect(
        find.text('Aktifkan GPS untuk melihat jarak dan petani terdekat'),
        findsOneWidget,
      );
      expect(find.text('Izinkan'), findsOneWidget);

      locationService.status = LocationStatus.granted;
      await tester.tap(find.text('Izinkan'));
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }

      expect(
        find.text('Aktifkan GPS untuk melihat jarak dan petani terdekat'),
        findsNothing,
      );
      expect(find.textContaining('800 m'), findsOneWidget);
    },
  );

  testWidgets('pull-to-refresh dan infinite scroll memuat halaman berikutnya', (
    tester,
  ) async {
    final catalogRepo = _FakeCatalogRepository(
      onFetch: (call) async {
        if (call.offset == 0) {
          return List.generate(20, (i) => _makeProduct(i));
        }
        return [_makeProduct(20, name: 'Produk Halaman 2')];
      },
    );
    final provider = CatalogProvider(
      catalogRepository: catalogRepo,
      categoryRepository: _FakeCategoryRepository(),
      locationService: _FakeLocationService(),
    );

    await tester.pumpWidget(_buildScreen(provider));
    await tester.pump();
    await tester.pump();

    // Infinite scroll ke bagian bawah grid 20 produk.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pump();
    await tester.pump();

    expect(catalogRepo.calls.any((call) => call.offset == 20), isTrue);
    expect(provider.products, hasLength(21));

    // Kembali ke atas lalu tarik untuk pull-to-refresh.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 3000));
    await tester.pump();
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(catalogRepo.calls.last.offset, 0);
  });

  testWidgets(
    'ketuk produk membuka S10 lalu memuat ulang katalog saat kembali',
    (tester) async {
      var fetchCount = 0;
      final catalogRepo = _FakeCatalogRepository(
        onFetch: (_) async {
          fetchCount++;
          return [
            _makeProduct(
              1,
              name: fetchCount == 1 ? 'Tomat Ceri' : 'Tomat Ceri Segar',
            ),
          ];
        },
      );
      final provider = CatalogProvider(
        catalogRepository: catalogRepo,
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(),
      );
      String? openedProductId;
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const CatalogHomeScreen()),
          GoRoute(
            path: AppRoutes.productDetail,
            builder: (_, state) {
              openedProductId = state.pathParameters['id'];
              return Scaffold(
                appBar: AppBar(title: const Text('Detail Produk')),
                body: Text('Produk $openedProductId'),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<CatalogProvider>.value(
          value: provider,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Tomat Ceri'), findsOneWidget);
      expect(catalogRepo.calls, hasLength(1));

      await tester.tap(find.byType(ProductCard));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(openedProductId, 'prod-1');
      expect(find.text('Detail Produk'), findsOneWidget);
      expect(find.text('Produk prod-1'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      expect(find.byType(CatalogHomeScreen), findsOneWidget);
      expect(catalogRepo.calls, hasLength(2));
      expect(find.text('Tomat Ceri Segar'), findsOneWidget);
    },
  );

  testWidgets(
    'bebas overflow di potret, lanskap, dan lanskap dengan keyboard',
    (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;

      final provider = CatalogProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetch: (_) async => [_makeProduct(1)],
        ),
        categoryRepository: _FakeCategoryRepository(),
        locationService: _FakeLocationService(status: LocationStatus.denied),
      );

      for (final (size, keyboard) in const [
        (Size(360, 640), 0.0),
        (Size(640, 360), 0.0),
        (Size(640, 360), 200.0),
      ]) {
        tester.view.physicalSize = size;
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpWidget(_buildScreen(provider));
        await tester.pump();
        await tester.pump();
      }
    },
  );
}
