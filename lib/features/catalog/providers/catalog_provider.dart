import 'dart:async';

import 'package:flutter/foundation.dart' hide Category;
import 'package:latlong2/latlong.dart';

import 'package:nyayur/core/data/category.dart';
import 'package:nyayur/core/data/category_repository.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';

/// Provider state untuk Beranda Katalog (S09).
class CatalogProvider extends ChangeNotifier {
  CatalogProvider({
    required this._catalogRepository,
    required this._categoryRepository,
    required this._locationService,
  });

  static const int pageSize = 20;
  static const Duration searchDebounceDuration = Duration(milliseconds: 400);

  final CatalogRepository _catalogRepository;
  final CategoryRepository _categoryRepository;
  final LocationService _locationService;

  List<CatalogProduct> _products = const [];
  List<Category> _categories = const [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  Object? _error;
  String _searchQuery = '';
  int? _selectedCategoryId;
  LocationStatus? _locationStatus;
  LatLng? _currentPosition;

  Timer? _debounceTimer;
  int _requestVersion = 0;
  bool _isDisposed = false;

  List<CatalogProduct> get products => _products;
  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  Object? get error => _error;
  String get searchQuery => _searchQuery;
  int? get selectedCategoryId => _selectedCategoryId;
  LocationStatus? get locationStatus => _locationStatus;
  bool get showLocationBanner =>
      _locationStatus != null && _locationStatus != LocationStatus.granted;

  /// Memuat kategori, memeriksa akses GPS, lalu memuat halaman pertama katalog.
  Future<void> initialize() => _loadCatalog(updateLocation: true);

  /// Memuat ulang katalog dari halaman pertama dan memperbarui status lokasi.
  Future<void> refresh() {
    _debounceTimer?.cancel();
    return _loadCatalog(updateLocation: true);
  }

  /// Memperbarui kata kunci pencarian dengan debounce 400 ms.
  void onSearchChanged(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _safeNotify();
    _debounceTimer?.cancel();
    _debounceTimer = Timer(searchDebounceDuration, () {
      _loadFirstPage();
    });
  }

  /// Memilih kategori (`null` untuk Semua) dan memuat ulang dari halaman pertama.
  Future<void> selectCategory(int? categoryId) async {
    if (_selectedCategoryId == categoryId) return;
    _debounceTimer?.cancel();
    _selectedCategoryId = categoryId;
    await _loadFirstPage();
  }

  /// Menghapus pencarian dan filter kategori lalu memuat ulang katalog.
  Future<void> clearFilters() async {
    _debounceTimer?.cancel();
    _searchQuery = '';
    _selectedCategoryId = null;
    await _loadFirstPage();
  }

  /// Memuat halaman berikutnya (20 produk) saat scroll mencapai bagian bawah.
  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;

    final version = _requestVersion;
    _isLoadingMore = true;
    _error = null;
    _safeNotify();

    try {
      final items = await _fetchPage(offset: _products.length);
      if (_isDisposed || version != _requestVersion) return;

      _products = [..._products, ...items];
      _hasMore = items.length >= pageSize;
    } catch (e) {
      if (_isDisposed || version != _requestVersion) return;
      _error = e;
    } finally {
      if (!_isDisposed && version == _requestVersion) {
        _isLoadingMore = false;
        _safeNotify();
      }
    }
  }

  /// Meminta izin lokasi atau membuka pengaturan sesuai status GPS (LK-06).
  Future<void> requestLocationOrOpenSettings() async {
    if (_locationStatus == LocationStatus.serviceDisabled) {
      await _locationService.openLocationSettings();
      return;
    }
    if (_locationStatus == LocationStatus.deniedForever) {
      await _locationService.openAppSettings();
      return;
    }

    await _updateLocation();
    if (_isDisposed) return;
    if (_locationStatus == LocationStatus.granted) {
      await _loadFirstPage();
    } else {
      _safeNotify();
    }
  }

  Future<void> _loadFirstPage() => _loadCatalog(updateLocation: false);

  Future<void> _loadCatalog({required bool updateLocation}) async {
    final version = ++_requestVersion;
    _isLoading = true;
    _isLoadingMore = false;
    _error = null;
    _safeNotify();

    try {
      await _loadCategoriesIfEmpty();
      if (updateLocation) {
        await _updateLocation();
      }
      if (_isDisposed || version != _requestVersion) return;

      final items = await _fetchPage(offset: 0);
      if (_isDisposed || version != _requestVersion) return;

      _products = items;
      _hasMore = items.length >= pageSize;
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

  Future<void> _loadCategoriesIfEmpty() async {
    if (_categories.isNotEmpty) return;
    _categories = await _categoryRepository.fetchAll();
  }

  Future<void> _updateLocation() async {
    final status = await _locationService.requestAccess();
    _locationStatus = status;
    if (status == LocationStatus.granted) {
      _currentPosition = await _locationService.currentPosition();
    } else {
      _currentPosition = null;
    }
  }

  Future<List<CatalogProduct>> _fetchPage({required int offset}) {
    return _catalogRepository.fetchCatalog(
      lat: _currentPosition?.latitude,
      lng: _currentPosition?.longitude,
      search: _searchQuery,
      categoryId: _selectedCategoryId,
      limit: pageSize,
      offset: offset,
    );
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _debounceTimer?.cancel();
    super.dispose();
  }
}
