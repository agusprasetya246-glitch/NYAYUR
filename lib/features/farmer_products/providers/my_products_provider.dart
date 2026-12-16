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
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;

  List<FarmerProduct> get products => List.unmodifiable(_products);
  MyProductsFilter get filter => _filter;
  Object? get error => _error;
  Object? get loadMoreError => _loadMoreError;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;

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
}
