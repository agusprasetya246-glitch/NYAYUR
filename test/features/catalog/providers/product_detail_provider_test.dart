import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/utils/haversine.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/providers/product_detail_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';
import 'package:nyayur/features/orders/models/cart_item.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';
import 'package:nyayur/features/orders/repositories/cart_repository.dart';

class _FakeCatalogRepository extends Fake implements CatalogRepository {
  _FakeCatalogRepository({this.onFetchDetail});

  final Future<CatalogProduct?> Function(String productId)? onFetchDetail;
  final List<String> fetchedIds = [];

  @override
  Future<CatalogProduct?> fetchProductDetail(String productId) async {
    fetchedIds.add(productId);
    if (onFetchDetail != null) {
      return onFetchDetail!(productId);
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

class _FakeCartRepository extends Fake implements CartRepository {
  @override
  Future<List<CartItem>> load(String userId) async => const [];

  @override
  Future<void> save(String userId, List<CartItem> items) async {}

  @override
  Future<void> clear(String userId) async {}
}

CatalogProduct _makeProduct({
  String id = 'prod-1',
  int stock = 5,
  double farmerLat = -8.130,
  double farmerLng = 115.100,
  String? avatarPath = 'farmer-1/avatar.jpg',
}) {
  return CatalogProduct(
    id: id,
    farmerId: 'farmer-1',
    farmerName: 'Made Sutama',
    farmerAvatarPath: avatarPath,
    farmerLat: farmerLat,
    farmerLng: farmerLng,
    name: 'Bayam Hijau',
    categoryName: 'Sayur Daun',
    description: 'Dipetik pagi hari.',
    price: 3000,
    unit: ProductUnit.ikat,
    unitNote: '±250 g',
    stock: stock,
    photoPaths: const ['seed/bayam.jpg', 'seed/bayam-2.jpg'],
    createdAt: DateTime.utc(2026, 12, 13),
  );
}

void main() {
  test(
    'load memuat detail, URL foto/avatar, dan menghitung jarak Haversine',
    () async {
      const buyerPos = LatLng(-8.112, 115.088);
      final product = _makeProduct();
      final provider = ProductDetailProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchDetail: (_) async => product,
        ),
        locationService: _FakeLocationService(position: buyerPos),
      );

      await provider.load('prod-1');

      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(provider.isNotFound, isFalse);
      expect(provider.product, same(product));
      expect(provider.photoUrls, [
        'https://cdn.contoh.id/product-photos/seed/bayam.jpg',
        'https://cdn.contoh.id/product-photos/seed/bayam-2.jpg',
      ]);
      expect(
        provider.farmerAvatarUrl,
        'https://cdn.contoh.id/avatars/farmer-1/avatar.jpg',
      );
      expect(
        provider.distanceKm,
        closeTo(
          haversineKm(
            buyerPos.latitude,
            buyerPos.longitude,
            product.farmerLat,
            product.farmerLng,
          ),
          1e-9,
        ),
      );
    },
  );

  test(
    'load tetap berhasil dengan distanceKm null saat GPS tidak tersedia',
    () async {
      final provider = ProductDetailProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchDetail: (_) async => _makeProduct(avatarPath: null),
        ),
        locationService: _FakeLocationService(position: null),
      );

      await provider.load('prod-1');

      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(provider.isNotFound, isFalse);
      expect(provider.distanceKm, isNull);
      expect(provider.farmerAvatarUrl, isNull);
    },
  );

  test('load menandai isNotFound saat produk tidak tersedia', () async {
    final provider = ProductDetailProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchDetail: (_) async => null,
      ),
      locationService: _FakeLocationService(),
    );

    await provider.load('missing-id');

    expect(provider.isLoading, isFalse);
    expect(provider.isNotFound, isTrue);
    expect(provider.product, isNull);
    expect(provider.error, isNull);
  });

  test('load menyimpan error saat koneksi gagal', () async {
    final provider = ProductDetailProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchDetail: (_) async => throw const SocketException('offline'),
      ),
      locationService: _FakeLocationService(),
    );

    await provider.load('prod-1');

    expect(provider.isLoading, isFalse);
    expect(provider.isNotFound, isFalse);
    expect(provider.error, isA<SocketException>());
  });

  test(
    'load ulang memperbarui stok terbaru dan mengabaikan respons lama',
    () async {
      final firstCompleter = Completer<CatalogProduct?>();
      final secondCompleter = Completer<CatalogProduct?>();
      var call = 0;

      final provider = ProductDetailProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchDetail: (_) {
            call++;
            return call == 1 ? firstCompleter.future : secondCompleter.future;
          },
        ),
        locationService: _FakeLocationService(),
      );

      final firstLoad = provider.load('prod-1');
      final secondLoad = provider.load('prod-1');

      secondCompleter.complete(_makeProduct(stock: 2));
      await secondLoad;
      expect(provider.product?.stock, 2);

      firstCompleter.complete(_makeProduct(stock: 9));
      await firstLoad;
      expect(provider.product?.stock, 2);
    },
  );

  test(
    'pengatur jumlah menjaga batas minimal 1 dan maksimal stok minus keranjang',
    () async {
      final provider = ProductDetailProvider(
        catalogRepository: _FakeCatalogRepository(
          onFetchDetail: (_) async => _makeProduct(stock: 5),
        ),
        locationService: _FakeLocationService(),
      );

      await provider.load('prod-1');
      expect(provider.quantity, 1);

      provider.decrementQuantity();
      expect(provider.quantity, 1);

      // Di keranjang sudah ada 3, sisa maksimal yang boleh ditambah adalah 2.
      provider.incrementQuantity(inCartQuantity: 3);
      expect(provider.quantity, 2);
      expect(provider.quantityError, isNull);

      provider.incrementQuantity(inCartQuantity: 3);
      expect(provider.quantity, 2);
      expect(provider.quantityError, CartProvider.maxStockMessage);

      provider.decrementQuantity();
      expect(provider.quantity, 1);
      expect(provider.quantityError, isNull);
    },
  );

  test('addToCart menambah ke CartProvider dan menolak saat melebihi stok atau habis', () async {
    final cartProvider = CartProvider(
      _FakeCartRepository(),
      _FakeLocationService(),
    );
    final provider = ProductDetailProvider(
      catalogRepository: _FakeCatalogRepository(
        onFetchDetail: (id) async =>
            _makeProduct(id: id, stock: id == 'habis' ? 0 : 3),
      ),
      locationService: _FakeLocationService(),
    );

    await provider.load('prod-1');
    provider.incrementQuantity(inCartQuantity: 0);
    expect(provider.quantity, 2);

    final firstResult = await provider.addToCart(cartProvider);
    expect(firstResult, isNull);
    expect(cartProvider.quantityOf('prod-1'), 2);
    expect(cartProvider.itemCount, 2);
    expect(provider.quantity, 1);

    // Sisa stok adalah 1; mencoba menambah melebihi batas gagal dengan pesan KR-03.
    final secondResult = await provider.addToCart(cartProvider);
    expect(secondResult, isNull);
    expect(cartProvider.quantityOf('prod-1'), 3);

    final thirdResult = await provider.addToCart(cartProvider);
    expect(thirdResult, CartProvider.maxStockMessage);
    expect(provider.quantityError, CartProvider.maxStockMessage);

    // Produk berstok 0 ditolak.
    await provider.load('habis');
    expect(provider.isOutOfStock, isTrue);
    expect(
      await provider.addToCart(cartProvider),
      CartProvider.outOfStockMessage,
    );
  });
}
