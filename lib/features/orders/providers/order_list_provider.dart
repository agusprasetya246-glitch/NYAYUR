import 'package:flutter/foundation.dart';

import 'package:nyayur/core/data/user_role.dart';

import '../repositories/order_repository.dart';

/// State S15 Daftar Pesanan untuk tab Aktif dan Riwayat (PS-10, PS-12).
class OrderListProvider extends ChangeNotifier {
  OrderListProvider(this._repository);

  final OrderRepository _repository;

  static const int pageSize = OrderRepository.defaultPageSize;

  final Map<bool, List<OrderSummary>> _orders = {true: [], false: []};
  final Map<bool, bool> _loading = {true: false, false: false};
  final Map<bool, bool> _loadingMore = {true: false, false: false};
  final Map<bool, bool> _hasMore = {true: true, false: true};
  final Map<bool, Object?> _errors = {true: null, false: null};
  bool _disposed = false;

  List<OrderSummary> ordersFor(bool activeOnly) =>
      List.unmodifiable(_orders[activeOnly]!);

  bool isLoading(bool activeOnly) => _loading[activeOnly]!;

  bool isLoadingMore(bool activeOnly) => _loadingMore[activeOnly]!;

  bool hasMore(bool activeOnly) => _hasMore[activeOnly]!;

  Object? errorFor(bool activeOnly) => _errors[activeOnly];

  /// Memuat ulang halaman pertama (20 pesanan). Saat data lama belum ada,
  /// [isLoading] menjadi true sehingga screen menampilkan `SkeletonList`.
  Future<void> load({
    required UserRole role,
    required bool activeOnly,
  }) async {
    if (_loading[activeOnly]!) return;

    _loading[activeOnly] = true;
    _errors[activeOnly] = null;
    _safeNotify();

    try {
      final fetched = await _repository.fetchOrders(
        role: role,
        activeOnly: activeOnly,
        limit: pageSize,
        offset: 0,
      );
      if (_disposed) return;

      _orders[activeOnly] = fetched;
      _hasMore[activeOnly] = fetched.length >= pageSize;
    } catch (error) {
      _errors[activeOnly] = error;
    } finally {
      _loading[activeOnly] = false;
      _safeNotify();
    }
  }

  /// Alias tarik layar ke bawah untuk memuat ulang tab aktif (US-11-AC1).
  Future<void> refresh({
    required UserRole role,
    required bool activeOnly,
  }) => load(role: role, activeOnly: activeOnly);

  /// Memuat 20 pesanan berikutnya saat pengguna scroll mendekati akhir daftar.
  Future<void> loadMore({
    required UserRole role,
    required bool activeOnly,
  }) async {
    if (_loading[activeOnly]! ||
        _loadingMore[activeOnly]! ||
        !_hasMore[activeOnly]!) {
      return;
    }

    _loadingMore[activeOnly] = true;
    _safeNotify();

    try {
      final current = _orders[activeOnly]!;
      final nextPage = await _repository.fetchOrders(
        role: role,
        activeOnly: activeOnly,
        limit: pageSize,
        offset: current.length,
      );
      if (_disposed) return;

      _orders[activeOnly] = [...current, ...nextPage];
      _hasMore[activeOnly] = nextPage.length >= pageSize;
    } catch (error) {
      _errors[activeOnly] = error;
    } finally {
      _loadingMore[activeOnly] = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
