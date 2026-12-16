import 'package:flutter/foundation.dart';

import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/utils/haversine.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/models/farmer_store.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';

/// Provider state untuk Profil Toko Petani (S11).
class FarmerStoreProvider extends ChangeNotifier {
  FarmerStoreProvider({
    required this._catalogRepository,
    required this._locationService,
  });

  final CatalogRepository _catalogRepository;
  final LocationService _locationService;

  String? _farmerId;
  FarmerStore? _store;
  double? _distanceKm;
  String? _avatarUrl;
  Map<String, String?> _productPhotoUrls = const {};
  bool _isLoading = false;
  Object? _error;
  bool _isNotFound = false;

  int _requestVersion = 0;
  bool _isDisposed = false;

  String? get farmerId => _farmerId;
  FarmerStore? get store => _store;
  List<CatalogProduct> get products => _store?.products ?? const [];
  double? get distanceKm => _distanceKm;
  String? get avatarUrl => _avatarUrl;
  Map<String, String?> get productPhotoUrls => _productPhotoUrls;
  bool get isLoading => _isLoading;
  Object? get error => _error;
  bool get isNotFound => _isNotFound;

  /// Mengembalikan URL publik foto utama produk yang sudah disiapkan untuk [productId].
  String? productPhotoUrl(String productId) => _productPhotoUrls[productId];

  /// Memuat profil toko petani beserta produk aktif dan jarak dari GPS pembeli.
  Future<void> load(String farmerId) async {
    _farmerId = farmerId;
    final version = ++_requestVersion;
    _isLoading = true;
    _error = null;
    _isNotFound = false;
    _store = null;
    _distanceKm = null;
    _avatarUrl = null;
    _productPhotoUrls = const {};
    _safeNotify();

    await _fetchStore(farmerId, version: version);
  }

  /// Menyegarkan kembali data toko petani yang sedang aktif (pull-to-refresh).
  Future<void> refresh() async {
    final currentId = _farmerId;
    if (currentId == null) return;

    final version = ++_requestVersion;
    _isLoading = true;
    _error = null;
    _isNotFound = false;
    _safeNotify();

    await _fetchStore(currentId, version: version);
  }

  /// Mengulang pemuatan toko petani setelah kegagalan koneksi.
  Future<void> retry() async {
    final currentId = _farmerId;
    if (currentId == null) return;
    await load(currentId);
  }

  Future<void> _fetchStore(String farmerId, {required int version}) async {
    try {
      final fetched = await _catalogRepository.fetchFarmerStore(farmerId);
      if (_isDisposed || version != _requestVersion) return;

      if (fetched == null) {
        _clearStoreData();
        _isNotFound = true;
        return;
      }

      final resolvedAvatar = _catalogRepository.avatarUrl(fetched.avatarPath);
      final resolvedPhotos = <String, String?>{
        for (final product in fetched.products)
          product.id: product.photoPaths.isEmpty
              ? null
              : _catalogRepository.productPhotoUrl(product.photoPaths.first),
      };

      final position = await _locationService.currentPosition();
      if (_isDisposed || version != _requestVersion) return;

      _store = fetched;
      _avatarUrl = resolvedAvatar;
      _productPhotoUrls = Map<String, String?>.unmodifiable(resolvedPhotos);
      _distanceKm = position == null
          ? null
          : haversineKm(
              position.latitude,
              position.longitude,
              fetched.lat,
              fetched.lng,
            );
    } catch (e) {
      if (_isDisposed || version != _requestVersion) return;
      _clearStoreData();
      _error = e;
    } finally {
      if (!_isDisposed && version == _requestVersion) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  void _clearStoreData() {
    _store = null;
    _distanceKm = null;
    _avatarUrl = null;
    _productPhotoUrls = const {};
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
