import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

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
import 'package:nyayur/core/widgets/product_card.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';
import 'package:nyayur/features/catalog/catalog_routes.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/providers/catalog_provider.dart';
import 'package:nyayur/features/catalog/providers/product_detail_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';
import 'package:nyayur/features/catalog/screens/catalog_home_screen.dart';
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

class _FakeCatalogRepository extends Fake implements CatalogRepository {
  _FakeCatalogRepository({this.onFetchDetail, this.onFetchCatalog});

  final Future<CatalogProduct?> Function(String productId)? onFetchDetail;
  final Future<List<CatalogProduct>> Function()? onFetchCatalog;

  @override
  Future<List<CatalogProduct>> fetchCatalog({
    double? lat,
    double? lng,
    String? search,
    int? categoryId,
    int limit = 20,
    int offset = 0,
  }) async {
    if (onFetchCatalog != null) return onFetchCatalog!();
    return const [];
  }

  @override
  Future<CatalogProduct?> fetchProductDetail(String productId) async {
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

class _FakeCategoryRepository implements CategoryRepository {
  @override
  Future<List<Category>> fetchAll() async => const [
    Category(id: 1, name: 'Sayur Daun'),
  ];
}

class _FakeLocationService implements LocationService {
  final LatLng? position = const LatLng(-8.112, 115.088);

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

CatalogProduct _sampleProduct({int stock = 4, List<String>? photoPaths}) {
  return CatalogProduct(
    id: 'prod-1',
    farmerId: 'farmer-1',
    farmerName: 'Made Sutama',
    farmerAvatarPath: 'farmer-1/avatar.jpg',
    farmerLat: -8.120,
    farmerLng: 115.088,
    name: 'Bayam Hijau',
    categoryName: 'Sayur Daun',
    description: 'Dipetik segar setiap pagi.',
    price: 3000,
    unit: ProductUnit.ikat,
    unitNote: '±250 g',
    stock: stock,
    photoPaths: photoPaths ?? const ['seed/bayam-1.jpg', 'seed/bayam-2.jpg'],
    createdAt: DateTime.utc(2026, 12, 13),
  );
}

Widget _buildTestScreen({
  required ProductDetailProvider detailProvider,
  required CartProvider cartProvider,
  String productId = 'prod-1',
  void Function(String farmerId)? onOpenFarmerStore,
  VoidCallback? onOpenCart,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProductDetailProvider>.value(
        value: detailProvider,
      ),
      ChangeNotifierProvider<CartProvider>.value(value: cartProvider),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: ProductDetailScreen(
        productId: productId,
        onOpenFarmerStore: onOpenFarmerStore,
        onOpenCart: onOpenCart,
        imageProviderBuilder: (_) => MemoryImage(_localPngBytes),
      ),
    ),
  );
}

void main() {
  testWidgets('menampilkan SkeletonDetail saat memuat', (tester) async {
    final completer = Completer<CatalogProduct?>();
    final detailProvider = ProductDetailProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchDetail: (_) => completer.future,
      ),
      locationService: _FakeLocationService(),
    );
    final cartProvider = CartProvider(
      _FakeCartRepository(),
      _FakeLocationService(),
    );

    await tester.pumpWidget(
      _buildTestScreen(
        detailProvider: detailProvider,
        cartProvider: cartProvider,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(SkeletonDetail), findsOneWidget);

    completer.complete(null);
    await tester.pump();
  });

  testWidgets('menampilkan info lengkap, galeri foto geser, dan kartu petani', (
    tester,
  ) async {
    final detailProvider = ProductDetailProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchDetail: (_) async => _sampleProduct(),
      ),
      locationService: _FakeLocationService(),
    );
    final cartProvider = CartProvider(
      _FakeCartRepository(),
      _FakeLocationService(),
    );

    await tester.pumpWidget(
      _buildTestScreen(
        detailProvider: detailProvider,
        cartProvider: cartProvider,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Sayur Daun'), findsOneWidget);
    expect(find.text('Bayam Hijau'), findsOneWidget);
    expect(find.text('Isi per satuan: ±250 g'), findsOneWidget);
    expect(find.text('Stok tersedia: 4'), findsOneWidget);
    expect(find.text('Dipetik segar setiap pagi.'), findsOneWidget);
    expect(find.text('Made Sutama'), findsOneWidget);
    expect(find.textContaining('900 m'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-500, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
  });

  testWidgets(
    'menampilkan ErrorView saat gagal koneksi dan memuat ulang saat Coba lagi',
    (tester) async {
      var shouldFail = true;
      final detailProvider = ProductDetailProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchDetail: (_) async {
            if (shouldFail) throw const SocketException('offline');
            return _sampleProduct();
          },
        ),
        locationService: _FakeLocationService(),
      );
      final cartProvider = CartProvider(
        _FakeCartRepository(),
        _FakeLocationService(),
      );

      await tester.pumpWidget(
        _buildTestScreen(
          detailProvider: detailProvider,
          cartProvider: cartProvider,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Bayam Hijau'), findsOneWidget);
    },
  );

  testWidgets('menampilkan pesan saat produk tidak tersedia lagi', (
    tester,
  ) async {
    final detailProvider = ProductDetailProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchDetail: (_) async => null,
      ),
      locationService: _FakeLocationService(),
    );
    final cartProvider = CartProvider(
      _FakeCartRepository(),
      _FakeLocationService(),
    );

    await tester.pumpWidget(
      _buildTestScreen(
        detailProvider: detailProvider,
        cartProvider: cartProvider,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Produk tidak tersedia lagi'), findsOneWidget);
  });

  testWidgets(
    'stok 0 menampilkan label Habis dan menonaktifkan tombol tambah',
    (tester) async {
      final detailProvider = ProductDetailProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchDetail: (_) async => _sampleProduct(stock: 0),
        ),
        locationService: _FakeLocationService(),
      );
      final cartProvider = CartProvider(
        _FakeCartRepository(),
        _FakeLocationService(),
      );

      await tester.pumpWidget(
        _buildTestScreen(
          detailProvider: detailProvider,
          cartProvider: cartProvider,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Habis'), findsAtLeastNWidgets(1));
      final addButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Tambah ke Keranjang'),
      );
      expect(addButton.onPressed, isNull);
    },
  );

  testWidgets(
    'validasi jumlah dan integrasi keranjang menampilkan snackbar & aksi Lihat',
    (tester) async {
      var openCartCount = 0;
      final detailProvider = ProductDetailProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchDetail: (_) async => _sampleProduct(stock: 2),
        ),
        locationService: _FakeLocationService(),
      );
      final cartProvider = CartProvider(
        _FakeCartRepository(),
        _FakeLocationService(),
      );

      await tester.pumpWidget(
        _buildTestScreen(
          detailProvider: detailProvider,
          cartProvider: cartProvider,
          onOpenCart: () => openCartCount++,
        ),
      );
      await tester.pump();
      await tester.pump();

      // Tambah jumlah menjadi 2 (batas stok = 2), lalu tekan + lagi -> muncul pesan batas.
      await tester.ensureVisible(find.byTooltip('Tambah jumlah'));
      await tester.tap(find.byTooltip('Tambah jumlah'));
      await tester.pump();
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.byTooltip('Tambah jumlah'));
      await tester.pump();
      expect(find.text(CartProvider.maxStockMessage), findsOneWidget);

      // Tambah ke keranjang: jumlah item di keranjang & badge bertambah, snackbar tampil.
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Tambah ke Keranjang'),
      );
      await tester.tap(
        find.widgetWithText(FilledButton, 'Tambah ke Keranjang'),
      );
      await tester.pumpAndSettle();

      expect(cartProvider.itemCount, 2);
      expect(find.text('Di keranjang: 2'), findsOneWidget);
      expect(find.text('Ditambahkan ke keranjang'), findsOneWidget);
      expect(find.text('Lihat'), findsOneWidget);

      // Ketuk aksi Lihat pada snackbar dan ikon keranjang di AppBar.
      await tester.tap(find.text('Lihat'));
      await tester.pump();
      expect(openCartCount, 1);

      await tester.tap(find.byTooltip('Keranjang'));
      await tester.pump();
      expect(openCartCount, 2);
    },
  );

  testWidgets('ketuk kartu petani membuka S11 FarmerStoreScreen', (
    tester,
  ) async {
    final detailProvider = ProductDetailProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchDetail: (_) async => _sampleProduct(),
      ),
      locationService: _FakeLocationService(),
    );
    final cartProvider = CartProvider(
      _FakeCartRepository(),
      _FakeLocationService(),
    );

    await tester.pumpWidget(
      _buildTestScreen(
        detailProvider: detailProvider,
        cartProvider: cartProvider,
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.ensureVisible(find.text('Made Sutama'));
    await tester.tap(find.text('Made Sutama'));
    await tester.pumpAndSettle();

    expect(find.byType(FarmerStoreScreen), findsOneWidget);
    expect(find.text('Profil Toko Petani'), findsOneWidget);
  });

  testWidgets('tata letak aman tanpa overflow di potret dan lanskap', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    final detailProvider = ProductDetailProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchDetail: (_) async => _sampleProduct(),
      ),
      locationService: _FakeLocationService(),
    );
    final cartProvider = CartProvider(
      _FakeCartRepository(),
      _FakeLocationService(),
    );

    for (final size in const [Size(360, 640), Size(640, 360)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        _buildTestScreen(
          detailProvider: detailProvider,
          cartProvider: cartProvider,
        ),
      );
      await tester.pump();
      await tester.pump();
    }
  });

  testWidgets('navigasi GoRouter S09 -> S10 -> S11 dan Lihat ke S13', (
    tester,
  ) async {
    String? loadedProductId;
    final product = CatalogProduct(
      id: 'prod-route-1',
      farmerId: 'farmer-route-1',
      farmerName: 'Made Sutama',
      farmerLat: -8.120,
      farmerLng: 115.088,
      name: 'Kangkung Segar',
      categoryName: 'Sayur Daun',
      description: 'Dipetik hari ini.',
      price: 2500,
      unit: ProductUnit.ikat,
      stock: 5,
      photoPaths: const [],
      createdAt: DateTime.utc(2026, 12, 13),
    );
    final repo = _FakeCatalogRepository(
      onFetchCatalog: () async => [product],
      onFetchDetail: (id) async {
        loadedProductId = id;
        return product;
      },
    );
    final locationService = _FakeLocationService();
    final router = GoRouter(
      initialLocation: AppRoutes.catalog,
      routes: [
        GoRoute(
          path: AppRoutes.catalog,
          builder: (_, _) => const CatalogHomeScreen(),
        ),
        ...catalogRoutes,
        GoRoute(
          path: AppRoutes.cart,
          builder: (_, _) => const Scaffold(
            body: Center(child: Text('Halaman Keranjang S13')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => CatalogProvider(
              catalogRepository: repo,
              categoryRepository: _FakeCategoryRepository(),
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
            create: (_) => CartProvider(_FakeCartRepository(), locationService),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ProductCard));
    await tester.pumpAndSettle();

    expect(loadedProductId, 'prod-route-1');
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(find.text('Dipetik hari ini.'), findsOneWidget);

    await tester.ensureVisible(find.text('Made Sutama'));
    await tester.tap(find.text('Made Sutama'));
    await tester.pumpAndSettle();

    expect(find.byType(FarmerStoreScreen), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailScreen), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Tambah ke Keranjang'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah ke Keranjang'));
    await tester.pumpAndSettle();

    expect(find.text('Ditambahkan ke keranjang'), findsOneWidget);
    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();

    expect(find.text('Halaman Keranjang S13'), findsOneWidget);
  });

  testWidgets('navigasi GoRouter S09 -> S10 -> S11 dan Lihat ke S13', (
    tester,
  ) async {
    String? loadedProductId;
    final product = CatalogProduct(
      id: 'prod-route-1',
      farmerId: 'farmer-route-1',
      farmerName: 'Made Sutama',
      farmerLat: -8.120,
      farmerLng: 115.088,
      name: 'Kangkung Segar',
      categoryName: 'Sayur Daun',
      description: 'Dipetik hari ini.',
      price: 2500,
      unit: ProductUnit.ikat,
      stock: 5,
      photoPaths: const [],
      createdAt: DateTime.utc(2026, 12, 13),
    );
    final repo = _FakeCatalogRepository(
      onFetchCatalog: () async => [product],
      onFetchDetail: (id) async {
        loadedProductId = id;
        return product;
      },
    );
    final locationService = _FakeLocationService();
    final router = GoRouter(
      initialLocation: AppRoutes.catalog,
      routes: [
        GoRoute(
          path: AppRoutes.catalog,
          builder: (_, _) => const CatalogHomeScreen(),
        ),
        ...catalogRoutes,
        GoRoute(
          path: AppRoutes.cart,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Halaman Keranjang S13'))),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => CatalogProvider(
              catalogRepository: repo,
              categoryRepository: _FakeCategoryRepository(),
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
            create: (_) => CartProvider(_FakeCartRepository(), locationService),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ProductCard));
    await tester.pumpAndSettle();

    expect(loadedProductId, 'prod-route-1');
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(find.text('Dipetik hari ini.'), findsOneWidget);

    await tester.ensureVisible(find.text('Made Sutama'));
    await tester.tap(find.text('Made Sutama'));
    await tester.pumpAndSettle();

    expect(find.byType(FarmerStoreScreen), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailScreen), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Tambah ke Keranjang'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah ke Keranjang'));
    await tester.pumpAndSettle();

    expect(find.text('Ditambahkan ke keranjang'), findsOneWidget);
    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();

    expect(find.text('Halaman Keranjang S13'), findsOneWidget);
  });
}
