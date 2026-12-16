import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/utils/haversine.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';
import 'package:nyayur/features/orders/models/cart_item.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';

/// Provider state untuk Detail Produk (S10).
class ProductDetailProvider extends ChangeNotifier {
  ProductDetailProvider({
    required this._catalogRepository,
    required this._locationService,
  });

  final CatalogRepository _catalogRepository;
  final LocationService _locationService;

  CatalogProduct? _product;
  double? _distanceKm;
  List<String> _photoUrls = const [];
  String? _farmerAvatarUrl;
  bool _isLoading = false;
  Object? _error;
  bool _isNotFound = false;
  int _quantity = 1;
  String? _quantityError;

  int _requestVersion = 0;
  bool _isDisposed = false;

  CatalogProduct? get product => _product;
  double? get distanceKm => _distanceKm;
  List<String> get photoUrls => _photoUrls;
  String? get farmerAvatarUrl => _farmerAvatarUrl;
  bool get isLoading => _isLoading;
  Object? get error => _error;
  bool get isNotFound => _isNotFound;
  int get quantity => _quantity;
  String? get quantityError => _quantityError;
  bool get isOutOfStock => (_product?.stock ?? 0) <= 0;

  /// Sisa stok yang masih dapat ditambahkan dengan memperhitungkan jumlah di keranjang.
  int maxAddableQuantity(int inCartQuantity) =>
      max(0, (_product?.stock ?? 0) - inCartQuantity);

  /// Memuat detail serta stok terbaru produk dari server dan menghitung jarak petani.
  Future<void> load(String productId) async {
    final version = ++_requestVersion;
    _isLoading = true;
    _error = null;
    _isNotFound = false;
    _product = null;
    _distanceKm = null;
    _photoUrls = const [];
    _farmerAvatarUrl = null;
    _quantity = 1;
    _quantityError = null;
    _safeNotify();

    try {
      final detail = await _catalogRepository.fetchProductDetail(productId);
      if (_isDisposed || version != _requestVersion) return;

      if (detail == null) {
        _isNotFound = true;
        return;
      }

      _product = detail;
      _photoUrls = detail.photoPaths
          .map(_catalogRepository.productPhotoUrl)
          .whereType<String>()
          .toList();
      _farmerAvatarUrl = _catalogRepository.avatarUrl(detail.farmerAvatarPath);

      final position = await _locationService.currentPosition();
      if (_isDisposed || version != _requestVersion) return;

      _distanceKm = position == null
          ? null
          : haversineKm(
              position.latitude,
              position.longitude,
              detail.farmerLat,
              detail.farmerLng,
            );
    } catch (e) {
      if (_isDisposed || version != _requestVersion) return;
      _error = e;
    } finally {
      if (!_isDisposed && version == _requestVersion) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  /// Menambah jumlah yang akan dibeli dengan batas `stock - inCartQuantity`.
  void incrementQuantity({required int inCartQuantity}) {
    if (_product == null || isOutOfStock) return;
    final maxAddable = maxAddableQuantity(inCartQuantity);
    if (maxAddable <= 0 || _quantity >= maxAddable) {
      _quantityError = CartProvider.maxStockMessage;
      if (maxAddable > 0 && _quantity > maxAddable) {
        _quantity = maxAddable;
      }
      _safeNotify();
      return;
    }
    _quantity++;
    _quantityError = null;
    _safeNotify();
  }

  /// Mengurangi jumlah yang akan dibeli (minimal 1).
  void decrementQuantity() {
    if (_quantity <= 1) return;
    _quantity--;
    _quantityError = null;
    _safeNotify();
  }

  /// Menambahkan produk ke [cartProvider] dengan validasi stok terbaru (KR-03).
  /// Mengembalikan pesan kesalahan bila ditolak, atau `null` bila berhasil.
  Future<String?> addToCart(CartProvider cartProvider) async {
    final current = _product;
    if (current == null) return 'Produk tidak tersedia lagi';
    if (isOutOfStock) return CartProvider.outOfStockMessage;

    final inCart = cartProvider.quantityOf(current.id);
    final maxAddable = maxAddableQuantity(inCart);
    if (maxAddable <= 0 || _quantity > maxAddable) {
      _quantityError = CartProvider.maxStockMessage;
      if (maxAddable > 0 && _quantity > maxAddable) {
        _quantity = maxAddable;
      }
      _safeNotify();
      return CartProvider.maxStockMessage;
    }

    final item = CartItem(
      productId: current.id,
      quantity: _quantity,
      name: current.name,
      photoUrl: _photoUrls.isEmpty ? null : _photoUrls.first,
      price: current.price,
      unit: current.unit,
      stock: current.stock,
      farmerId: current.farmerId,
      farmerName: current.farmerName,
      farmerLat: current.farmerLat,
      farmerLng: current.farmerLng,
      updatedAt: DateTime.now(),
    );

    final message = await cartProvider.addItem(item);
    if (_isDisposed) return message;
    if (message != null) {
      _quantityError = message;
      _safeNotify();
      return message;
    }

    _quantity = 1;
    _quantityError = null;
    _safeNotify();
    return null;
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
