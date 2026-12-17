import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/map_preview.dart';
import 'package:nyayur/core/widgets/product_card.dart';
import 'package:nyayur/core/widgets/skeleton_grid.dart';
import 'package:nyayur/features/catalog/catalog_routes.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/models/farmer_store.dart';
import 'package:nyayur/features/catalog/providers/farmer_store_provider.dart';
import 'package:nyayur/features/catalog/providers/product_detail_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';
import 'package:nyayur/features/catalog/screens/farmer_store_screen.dart';
import 'package:nyayur/features/catalog/screens/product_detail_screen.dart';
import 'package:nyayur/features/orders/models/cart_item.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';
import 'package:nyayur/features/orders/repositories/cart_repository.dart';
import 'package:provider/provider.dart';

// PNG transparan 1x1 piksel untuk menguji gambar lokal tanpa internet.
final Uint8List _localPngBytes = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

void _ignoreTileError(TileImage tile, Object error, StackTrace? stackTrace) {}

class _FakeCatalogRepository extends Fake implements CatalogRepository {
  _FakeCatalogRepository({this.onFetchStore, this.onFetchDetail});

  final Future<FarmerStore?> Function(String farmerId)? onFetchStore;
  final Future<CatalogProduct?> Function(String productId)? onFetchDetail;
  final List<String> fetchedFarmerIds = [];
  final List<String> fetchedProductIds = [];

  @override
  Future<FarmerStore?> fetchFarmerStore(String farmerId) async {
    fetchedFarmerIds.add(farmerId);
    if (onFetchStore != null) return onFetchStore!(farmerId);
    return null;
  }

  @override
  Future<CatalogProduct?> fetchProductDetail(String productId) async {
    fetchedProductIds.add(productId);
    if (onFetchDetail != null) return onFetchDetail!(productId);
    return null;
  }

  @override
  String? productPhotoUrl(String path) =>
      path.trim().isEmpty ? null : 'local://$path';

  @override
  String? avatarUrl(String? path) =>
      (path == null || path.trim().isEmpty) ? null : 'local://$path';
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

class _FakeCartRepository extends Fake implements CartRepository {
  @override
  Future<List<CartItem>> load(String userId) async => const [];

  @override
  Future<void> save(String userId, List<CartItem> items) async {}

  @override
  Future<void> clear(String userId) async {}
}

CatalogProduct _makeProduct({
  required String id,
  required String name,
  int price = 3000,
  ProductUnit unit = ProductUnit.ikat,
  int stock = 10,
  List<String> photoPaths = const [],
}) {
  return CatalogProduct(
    id: id,
    farmerId: 'farmer-1',
    farmerName: 'Made Sutama',
    farmerAvatarPath: 'farmer-1/avatar.jpg',
    farmerLat: -8.120,
    farmerLng: 115.088,
    name: name,
    categoryName: 'Sayur Daun',
    description: 'Dipetik segar setiap pagi.',
    price: price,
    unit: unit,
    unitNote: '±250 g',
    stock: stock,
    photoPaths: photoPaths,
    createdAt: DateTime.utc(2026, 12, 13),
  );
}

FarmerStore _sampleStore({
  List<CatalogProduct>? products,
  String? bio = 'Sayur segar dipetik langsung dari kebun keluarga.',
  String? avatarPath = 'farmer-1/avatar.jpg',
}) {
  return FarmerStore(
    id: 'farmer-1',
    fullName: 'Made Sutama',
    phone: '081234567801',
    avatarPath: avatarPath,
    bio: bio,
    lat: -8.120,
    lng: 115.088,
    landmark: 'Kebun sayur di samping balai banjar',
    openingHours: 'Setiap hari 07.00–17.00',
    products:
        products ??
        [
          _makeProduct(
            id: 'prod-1',
            name: 'Bayam Hijau',
            price: 3000,
            unit: ProductUnit.ikat,
            stock: 12,
            photoPaths: const ['seed/bayam.jpg'],
          ),
          _makeProduct(
            id: 'prod-habis',
            name: 'Cabai Rawit',
            price: 8000,
            unit: ProductUnit.pack,
            stock: 0,
            photoPaths: const ['seed/cabai-rawit.jpg'],
          ),
        ],
  );
}

Widget _buildTestScreen({
  required FarmerStoreProvider provider,
  String farmerId = 'farmer-1',
  void Function(CatalogProduct product)? onProductTap,
  Future<bool> Function(Uri uri)? urlLauncher,
}) {
  return ChangeNotifierProvider<FarmerStoreProvider>.value(
    value: provider,
    child: MaterialApp(
      theme: AppTheme.light,
      home: FarmerStoreScreen(
        farmerId: farmerId,
        onProductTap: onProductTap,
        imageProviderBuilder: (_) => MemoryImage(_localPngBytes),
        errorTileCallback: _ignoreTileError,
        urlLauncher: urlLauncher,
      ),
    ),
  );
}

void main() {
  testWidgets('menampilkan SkeletonGrid saat kondisi memuat', (tester) async {
    final completer = Completer<FarmerStore?>();
    final provider = FarmerStoreProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchStore: (_) => completer.future,
      ),
      locationService: _FakeLocationService(),
    );

    await tester.pumpWidget(_buildTestScreen(provider: provider));
    await tester.pump();
    await tester.pump();

    expect(find.byType(SkeletonGrid), findsOneWidget);

    completer.complete(null);
    await tester.pump();
  });

  testWidgets(
    'menampilkan profil petani, deskripsi, jarak, lokasi pengambilan, dan MapPreview dengan pin',
    (tester) async {
      final store = _sampleStore();
      final provider = FarmerStoreProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchStore: (_) async => store,
        ),
        locationService: _FakeLocationService(),
      );

      await tester.pumpWidget(_buildTestScreen(provider: provider));
      await tester.pump();
      await tester.pump();

      expect(find.text('Profil Toko Petani'), findsOneWidget);
      expect(find.text('Made Sutama'), findsOneWidget);
      expect(
        find.text('Sayur segar dipetik langsung dari kebun keluarga.'),
        findsOneWidget,
      );
      expect(find.textContaining('900 m'), findsOneWidget);
      expect(find.text('Lokasi Pengambilan'), findsOneWidget);
      expect(find.text('Kebun sayur di samping balai banjar'), findsOneWidget);
      expect(find.text('Setiap hari 07.00–17.00'), findsOneWidget);

      expect(find.byType(MapPreview), findsOneWidget);
      final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
      expect(markerLayer.markers, hasLength(1));
      expect(markerLayer.markers.single.point, const LatLng(-8.120, 115.088));
    },
  );

  testWidgets(
    'tombol Hubungi via WhatsApp membuka URI wa.me dengan nomor 628 dan pesan awal S11',
    (tester) async {
      Uri? launchedUri;
      final provider = FarmerStoreProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchStore: (_) async => _sampleStore(),
        ),
        locationService: _FakeLocationService(),
      );

      await tester.pumpWidget(
        _buildTestScreen(
          provider: provider,
          urlLauncher: (uri) async {
            launchedUri = uri;
            return true;
          },
        ),
      );
      await tester.pump();
      await tester.pump();

      final buttonFinder = find.text('Hubungi via WhatsApp');
      await tester.ensureVisible(buttonFinder);
      await tester.tap(buttonFinder);
      await tester.pump();

      expect(launchedUri, isNotNull);
      expect(launchedUri!.scheme, 'https');
      expect(launchedUri!.host, 'wa.me');
      expect(launchedUri!.path, '/6281234567801');
      expect(
        launchedUri!.queryParameters['text'],
        'Halo, saya melihat toko Anda di Nyayur.',
      );
    },
  );

  testWidgets(
    'grid ProductCard menampilkan semua produk aktif termasuk stok 0 berlabel Habis dan responsif 2/3/4 kolom',
    (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;

      final provider = FarmerStoreProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchStore: (_) async => _sampleStore(),
        ),
        locationService: _FakeLocationService(),
      );

      for (final (width, expectedColumns) in const [
        (360.0, 2),
        (700.0, 3),
        (900.0, 4),
      ]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpWidget(_buildTestScreen(provider: provider));
        await tester.pump();
        await tester.pump();

        expect(find.byType(ProductCard), findsNWidgets(2));
        expect(find.text('Bayam Hijau'), findsOneWidget);
        expect(find.text('Cabai Rawit'), findsOneWidget);
        expect(find.text('Habis'), findsOneWidget);

        final sliverGrid = tester.widget<SliverGrid>(find.byType(SliverGrid));
        final delegate =
            sliverGrid.gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount;
        expect(delegate.crossAxisCount, expectedColumns);
      }
    },
  );

  testWidgets(
    'ketuk produk di S11 menavigasi ke S10 dengan productId yang benar termasuk produk Habis',
    (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 900);

      final bayam = _makeProduct(id: 'prod-1', name: 'Bayam Hijau', stock: 12);
      final cabaiHabis = _makeProduct(
        id: 'prod-habis',
        name: 'Cabai Rawit',
        price: 8000,
        unit: ProductUnit.pack,
        stock: 0,
      );
      final store = _sampleStore(products: [bayam, cabaiHabis]);
      final repo = _FakeCatalogRepository(
        onFetchStore: (_) async => store,
        onFetchDetail: (id) async => id == 'prod-habis' ? cabaiHabis : bayam,
      );
      final locationService = _FakeLocationService();

      final router = GoRouter(
        initialLocation: '/farmers/farmer-1',
        routes: [...catalogRoutes],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => FarmerStoreProvider(
                catalogRepository: repo,
                locationService: locationService,
              ),
            ),
            ChangeNotifierProvider(
              create: (_) => ProductDetailProvider(
                catalogRepository: repo,
                locationService: locationService,
              ),
            ),
            ChangeNotifierProvider(
              create: (_) =>
                  CartProvider(_FakeCartRepository(), locationService),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(repo.fetchedFarmerIds, ['farmer-1']);
      expect(find.byType(FarmerStoreScreen), findsOneWidget);

      // Ketuk produk berstok 0 -> S10 terbuka dengan productId 'prod-habis' dan tombol tambah nonaktif.
      await tester.ensureVisible(find.text('Cabai Rawit'));
      await tester.tap(find.text('Cabai Rawit'));
      await tester.pumpAndSettle();

      expect(repo.fetchedProductIds.last, 'prod-habis');
      expect(find.byType(ProductDetailScreen), findsOneWidget);
      final addButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Tambah ke Keranjang'),
      );
      expect(addButton.onPressed, isNull);

      // Kembali ke S11 lalu ketuk produk tersedia -> S10 terbuka dengan productId 'prod-1'.
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(FarmerStoreScreen), findsOneWidget);

      await tester.ensureVisible(find.text('Bayam Hijau'));
      await tester.tap(find.text('Bayam Hijau'));
      await tester.pumpAndSettle();

      expect(repo.fetchedProductIds.last, 'prod-1');
      expect(find.byType(ProductDetailScreen), findsOneWidget);
      expect(find.text('Stok tersedia: 12'), findsOneWidget);
    },
  );

  testWidgets(
    'menampilkan pesan kosong "Petani ini belum punya produk" saat daftar produk kosong',
    (tester) async {
      final provider = FarmerStoreProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchStore: (_) async => _sampleStore(products: const []),
        ),
        locationService: _FakeLocationService(position: null),
      );

      await tester.pumpWidget(_buildTestScreen(provider: provider));
      await tester.pump();
      await tester.pump();

      expect(find.text('Made Sutama'), findsOneWidget);
      expect(find.text('Petani ini belum punya produk'), findsOneWidget);
      expect(find.byType(ProductCard), findsNothing);
    },
  );

  testWidgets(
    'gagal koneksi menampilkan ErrorView dan tombol Coba lagi memuat ulang data',
    (tester) async {
      var shouldFail = true;
      final repo = _FakeCatalogRepository(
        onFetchStore: (_) async {
          if (shouldFail) throw const SocketException('offline');
          return _sampleStore();
        },
      );
      final provider = FarmerStoreProvider(
        catalogRepository: repo,
        locationService: _FakeLocationService(),
      );

      await tester.pumpWidget(_buildTestScreen(provider: provider));
      await tester.pump();
      await tester.pump();

      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      await tester.pump();

      expect(repo.fetchedFarmerIds, hasLength(2));
      expect(find.text('Made Sutama'), findsOneWidget);
      expect(find.text('Bayam Hijau'), findsOneWidget);
    },
  );

  testWidgets('pull-to-refresh memuat ulang data toko dan daftar produk', (
    tester,
  ) async {
    var refreshBatch = 1;
    final repo = _FakeCatalogRepository(
      onFetchStore: (_) async => _sampleStore(
        products: [
          _makeProduct(
            id: 'prod-$refreshBatch',
            name: 'Sayur Batch $refreshBatch',
          ),
        ],
      ),
    );
    final provider = FarmerStoreProvider(
      catalogRepository: repo,
      locationService: _FakeLocationService(),
    );

    await tester.pumpWidget(_buildTestScreen(provider: provider));
    await tester.pump();
    await tester.pump();

    expect(find.text('Sayur Batch 1'), findsOneWidget);

    refreshBatch = 2;
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(repo.fetchedFarmerIds, hasLength(2));
    expect(find.text('Sayur Batch 2'), findsOneWidget);
  });

  testWidgets(
    'refresh gagal dengan SocketException setelah data tampil memunculkan ErrorView lalu Coba lagi memulihkan data',
    (tester) async {
      var shouldFail = false;
      var refreshBatch = 1;
      final repo = _FakeCatalogRepository(
        onFetchStore: (_) async {
          if (shouldFail) throw const SocketException('offline');
          return _sampleStore(
            products: [
              _makeProduct(
                id: 'prod-$refreshBatch',
                name: 'Sayur Batch $refreshBatch',
              ),
            ],
          );
        },
      );
      final provider = FarmerStoreProvider(
        catalogRepository: repo,
        locationService: _FakeLocationService(),
      );

      await tester.pumpWidget(_buildTestScreen(provider: provider));
      await tester.pump();
      await tester.pump();

      expect(find.text('Sayur Batch 1'), findsOneWidget);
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
      expect(find.text('Sayur Batch 1'), findsNothing);

      shouldFail = false;
      refreshBatch = 2;
      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ErrorView), findsNothing);
      expect(find.text('Sayur Batch 2'), findsOneWidget);
    },
  );

  testWidgets(
    'tata letak bebas overflow pada portrait (360x640) dan landscape (640x360)',
    (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;

      for (final products in [
        null, // kondisi dengan produk
        const <CatalogProduct>[], // kondisi produk kosong
      ]) {
        final provider = FarmerStoreProvider(
          catalogRepository: _FakeCatalogRepository(
            onFetchStore: (_) async =>
                _sampleStore(products: products, avatarPath: null),
          ),
          locationService: _FakeLocationService(),
        );

        for (final (size, keyboard) in const [
          (Size(360, 640), 0.0),
          (Size(640, 360), 0.0),
          (Size(640, 360), 200.0),
        ]) {
          tester.view.physicalSize = size;
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
          await tester.pumpWidget(_buildTestScreen(provider: provider));
          await tester.pump();
          await tester.pump();
        }
      }
    },
  );
}
