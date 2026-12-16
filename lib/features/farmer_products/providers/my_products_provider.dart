import 'package:flutter/foundation.dart';

import '../models/farmer_product.dart';
import '../repositories/farmer_product_repository.dart';

enum MyProductsFilter { all, active, inactive, outOfStock }

class MyProductsProvider extends ChangeNotifier {
  MyProductsProvider(this._repository);

  final FarmerProductRepository _repository;

  final List<FarmerProduct> _products = [];
  MyProductsFilter _filter = MyProductsFilter.all;
  Object? _error;
  Object? _loadMoreError;
  String? _farmerId;
  FarmerProduct? _detailProduct;
  Object? _detailError;
  Object? _actionError;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _loadingDetail = false;
  bool _savingStock = false;
  bool _updatingActive = false;
  bool _archiving = false;

  List<FarmerProduct> get products => List.unmodifiable(_products);
  MyProductsFilter get filter => _filter;
  Object? get error => _error;
  Object? get loadMoreError => _loadMoreError;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  FarmerProduct? get detailProduct => _detailProduct;
  Object? get detailError => _detailError;
  Object? get actionError => _actionError;
  bool get loadingDetail => _loadingDetail;
  bool get savingStock => _savingStock;
  bool get updatingActive => _updatingActive;
  bool get archiving => _archiving;

  List<FarmerProduct> get filteredProducts => switch (_filter) {
    MyProductsFilter.all => products,
    MyProductsFilter.active =>
      _products.where((product) => product.isActive).toList(),
    MyProductsFilter.inactive =>
      _products.where((product) => !product.isActive).toList(),
    MyProductsFilter.outOfStock =>
      _products.where((product) => product.stock == 0).toList(),
  };

  Future<void> load(String farmerId) async {
    if (_loading || _loadingMore) return;
    _farmerId = farmerId;
    _loading = true;
    _error = null;
    _loadMoreError = null;
    _hasMore = true;
    _products.clear();
    notifyListeners();
    try {
      final page = await _repository.fetchPage(farmerId: farmerId, offset: 0);
      _products.addAll(page);
      _hasMore = page.length == FarmerProductRepository.pageSize;
    } catch (error) {
      _error = error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    final farmerId = _farmerId;
    if (farmerId == null || _loading || _loadingMore || !_hasMore) return;

    _loadingMore = true;
    _loadMoreError = null;
    notifyListeners();
    try {
      final page = await _repository.fetchPage(
        farmerId: farmerId,
        offset: _products.length,
      );
      _products.addAll(page);
      _hasMore = page.length == FarmerProductRepository.pageSize;
    } catch (error) {
      _loadMoreError = error;
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  void setFilter(MyProductsFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  Future<void> loadDetail({
    required String farmerId,
    required String productId,
  }) async {
    _farmerId = farmerId;
    _loadingDetail = true;
    _detailError = null;
    _detailProduct = null;
    notifyListeners();
    try {
      _detailProduct = await _repository.fetchFarmerProduct(
        farmerId: farmerId,
        productId: productId,
      );
    } catch (error) {
      _detailError = error;
    } finally {
      _loadingDetail = false;
      notifyListeners();
    }
  }

  Future<bool> updateStock(int stock) async {
    final product = _detailProduct;
    final farmerId = _farmerId;
    if (_savingStock || product == null || farmerId == null) return false;
    _savingStock = true;
    _actionError = null;
    notifyListeners();
    try {
      await _repository.updateStock(
        farmerId: farmerId,
        productId: product.id,
        stock: stock,
      );
      await _refreshDetail(farmerId, product.id);
      return true;
    } catch (error) {
      _actionError = error;
      return false;
    } finally {
      _savingStock = false;
      notifyListeners();
    }
  }

  Future<bool> updateActive(bool isActive) async {
    final product = _detailProduct;
    final farmerId = _farmerId;
    if (_updatingActive || product == null || farmerId == null) return false;
    _updatingActive = true;
    _actionError = null;
    notifyListeners();
    try {
      await _repository.updateActive(
        farmerId: farmerId,
        productId: product.id,
        isActive: isActive,
      );
      await _refreshDetail(farmerId, product.id);
      return true;
    } catch (error) {
      _actionError = error;
      return false;
    } finally {
      _updatingActive = false;
      notifyListeners();
    }
  }

  Future<bool> archiveDetail() async {
    final product = _detailProduct;
    final farmerId = _farmerId;
    if (_archiving || product == null || farmerId == null) return false;
    _archiving = true;
    _actionError = null;
    notifyListeners();
    try {
      await _repository.archive(farmerId: farmerId, productId: product.id);
      _products.removeWhere((item) => item.id == product.id);
      _detailProduct = null;
      return true;
    } catch (error) {
      _actionError = error;
      return false;
    } finally {
      _archiving = false;
      notifyListeners();
    }
  }

  Future<void> _refreshDetail(String farmerId, String productId) async {
    _detailProduct = await _repository.fetchFarmerProduct(
      farmerId: farmerId,
      productId: productId,
    );
    if (_detailProduct == null) {
      _products.removeWhere((item) => item.id == productId);
    }
  }
}
