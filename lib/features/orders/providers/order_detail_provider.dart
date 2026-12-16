import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/utils/haversine.dart';
import 'package:nyayur/core/utils/network_error.dart';

import '../repositories/order_repository.dart';

/// Definisi satu tombol aksi perubahan status di S16 (PS-04, PS-05).
typedef OrderAction = ({
  OrderStatus targetStatus,
  String label,
  bool requiresReason,
  List<String> reasonOptions,
});

/// State S16 Detail Pesanan (AK-05, PR-07, PS-04 sampai PS-11).
class OrderDetailProvider extends ChangeNotifier {
  OrderDetailProvider(this._repository, this._locationService);

  final OrderRepository _repository;
  final LocationService _locationService;

  static const farmerRejectReasons = [
    'Stok habis atau tidak cukup',
    'Tidak bisa melayani',
    'Lainnya',
  ];

  static const farmerCancelReasons = [
    'Stok habis atau tidak cukup',
    'Tidak bisa melayani',
    'Pembeli tidak datang',
    'Lainnya',
  ];

  static const buyerCancelReasons = [
    'Salah pesan',
    'Tidak jadi membeli',
    'Lainnya',
  ];

  OrderDetail? _detail;
  LatLng? _buyerPosition;
  bool _loading = false;
  bool _submitting = false;
  Object? _error;
  String? _actionMessage;
  bool _disposed = false;

  OrderDetail? get detail => _detail;
  bool get loading => _loading;
  bool get submitting => _submitting;
  Object? get error => _error;
  String? get actionMessage => _actionMessage;

  /// Jarak garis lurus ke lokasi pengambilan dalam km (LK-05, LK-06).
  double? get distanceKm {
    final pos = _buyerPosition;
    final lat = _detail?.pickupLat;
    final lng = _detail?.pickupLng;
    if (pos == null || lat == null || lng == null) return null;
    return haversineKm(pos.latitude, pos.longitude, lat, lng);
  }

  /// Matriks tombol aksi sesuai peran dan status pada tabel S16 (PS-04, PS-05).
  static List<OrderAction> availableActions(
    UserRole role,
    OrderStatus status,
  ) => switch ((role, status)) {
    (UserRole.farmer, OrderStatus.pending) => const [
      (
        targetStatus: OrderStatus.accepted,
        label: 'Terima',
        requiresReason: false,
        reasonOptions: <String>[],
      ),
      (
        targetStatus: OrderStatus.rejected,
        label: 'Tolak',
        requiresReason: true,
        reasonOptions: farmerRejectReasons,
      ),
    ],
    (UserRole.farmer, OrderStatus.accepted) => const [
      (
        targetStatus: OrderStatus.ready,
        label: 'Tandai siap diambil',
        requiresReason: false,
        reasonOptions: <String>[],
      ),
      (
        targetStatus: OrderStatus.cancelled,
        label: 'Batalkan',
        requiresReason: true,
        reasonOptions: farmerCancelReasons,
      ),
    ],
    (UserRole.farmer, OrderStatus.ready) => const [
      (
        targetStatus: OrderStatus.completed,
        label: 'Tandai selesai',
        requiresReason: false,
        reasonOptions: <String>[],
      ),
      (
        targetStatus: OrderStatus.cancelled,
        label: 'Batalkan',
        requiresReason: true,
        reasonOptions: farmerCancelReasons,
      ),
    ],
    (UserRole.buyer, OrderStatus.pending) => const [
      (
        targetStatus: OrderStatus.cancelled,
        label: 'Batalkan',
        requiresReason: true,
        reasonOptions: buyerCancelReasons,
      ),
    ],
    _ => const [],
  };

  Future<void> load(String orderId) async {
    _loading = true;
    _error = null;
    _actionMessage = null;
    _safeNotify();

    try {
      final fetched = await _repository.fetchOrderDetail(orderId);
      if (_disposed) return;
      _detail = fetched;
      _buyerPosition = await _locationService.currentPosition();
    } catch (error) {
      _error = error;
    } finally {
      _loading = false;
      _safeNotify();
    }
  }

  Future<void> refresh(String orderId) => load(orderId);

  /// Mengubah status pesanan lewat RPC `update_order_status`. Jika status sudah
  /// berubah di server, menyimpan pesan `"Status pesanan sudah berubah"` dan
  /// memuat ulang detail pesanan.
  Future<bool> changeStatus({
    required String orderId,
    required OrderStatus newStatus,
    String? reason,
  }) async {
    if (_submitting) return false;

    _submitting = true;
    _actionMessage = null;
    _safeNotify();

    try {
      await _repository.updateOrderStatus(
        orderId: orderId,
        newStatus: newStatus,
        reason: reason,
      );
      if (_disposed) return false;
      await _reloadSilently(orderId);
      return true;
    } on OrderStatusChangedException catch (error) {
      _actionMessage = error.message;
      await _reloadSilently(orderId);
      return false;
    } catch (error) {
      _actionMessage = switch (error) {
        _ when isNetworkError(error) => 'Tidak ada koneksi internet',
        PostgrestException(:final message) when message.trim().isNotEmpty =>
          message,
        _ => 'Gagal memperbarui status pesanan',
      };
      return false;
    } finally {
      _submitting = false;
      _safeNotify();
    }
  }

  void clearActionMessage() {
    _actionMessage = null;
  }

  Future<void> _reloadSilently(String orderId) async {
    try {
      final fetched = await _repository.fetchOrderDetail(orderId);
      if (!_disposed) {
        _detail = fetched;
        _error = null;
      }
    } catch (_) {
      // Abaikan jika gagal memuat ulang setelah aksi; detail lama tetap tampil.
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
