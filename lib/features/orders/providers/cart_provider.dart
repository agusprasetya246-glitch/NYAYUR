import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/utils/formatters.dart';
import 'package:nyayur/core/utils/haversine.dart';

import '../models/cart_item.dart';
import '../repositories/cart_repository.dart';

/// State keranjang per akun (KR-01 sampai KR-06, AK-06). Dipakai juga oleh
/// modul `catalog` (S10 Detail Produk) untuk menambah dan membaca jumlah item.
class CartProvider extends ChangeNotifier {
  CartProvider(this._repository, this._locationService);

  final CartRepository _repository;
  final LocationService _locationService;

  static const maxStockMessage = 'Jumlah di keranjang sudah mencapai stok';
  static const outOfStockMessage = 'Habis';

  String? _userId;
  List<CartItem> _items = [];
  bool _refreshing = false;
  Object? _refreshError;
  DateTime? _lastSyncedAt;
  LatLng? _buyerPosition;
  bool _disposed = false;

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  bool get refreshing => _refreshing;
  Object? get refreshError => _refreshError;
  bool get refreshFailed => _refreshError != null;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// Total jumlah unit seluruh item di keranjang (ikon S10 & tab Keranjang).
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  /// Total harga hanya untuk item yang memenuhi [CartItem.canCheckout]
  /// (tidak termasuk item berlabel "Habis" atau "Tidak tersedia", KR-05).
  int get totalAmount => _items
      .where((item) => item.canCheckout)
      .fold(0, (sum, item) => sum + item.subtotal);

  bool get canCheckout =>
      !refreshFailed && _items.any((item) => item.canCheckout);

  bool get hasUnavailableItems => _items.any((item) => item.isUnavailable);

  /// Item dikelompokkan berdasarkan `farmerId` dengan urutan kemunculan awal
  /// (KR-02).
  Map<String, List<CartItem>> get groupedByFarmer {
    final grouped = <String, List<CartItem>>{};
    for (final item in _items) {
      grouped.putIfAbsent(item.farmerId, () => []).add(item);
    }
    return grouped;
  }

  /// Keterangan waktu singkat untuk mode offline/gagal (KR-06).
  String? get lastSyncedLabel {
    final time = _lastSyncedAt ?? _oldestUpdatedAt();
    return time == null ? null : formatShortDateTime(time);
  }

  /// Jumlah produk tertentu yang sudah ada di keranjang (KR-03).
  int quantityOf(String productId) {
    for (final item in _items) {
      if (item.productId == productId) return item.quantity;
    }
    return 0;
  }

  /// Jarak garis lurus ke petani item dalam km, atau `null` bila GPS / lokasi
  /// petani tidak tersedia (LK-05, LK-06).
  double? distanceToFarmer(CartItem item) {
    final pos = _buyerPosition;
    final lat = item.farmerLat;
    final lng = item.farmerLng;
    if (pos == null || lat == null || lng == null) return null;
    return haversineKm(pos.latitude, pos.longitude, lat, lng);
  }

  /// Disambungkan lewat `ChangeNotifierProxyProvider` ke `AuthProvider`.
  /// Menjalankan operasi penyimpanan secara async agar aman dipanggil saat build.
  void syncAuth(String? userId) {
    if (_userId == userId) return;
    final previousUserId = _userId;
    _userId = userId;

    _items = [];
    _refreshError = null;
    _lastSyncedAt = null;
    _buyerPosition = null;
    _refreshing = false;

    unawaited(_handleAuthChange(previousUserId: previousUserId, nextUserId: userId));
  }

  Future<void> _handleAuthChange({
    required String? previousUserId,
    required String? nextUserId,
  }) async {
    if (previousUserId != null) {
      await _repository.clear(previousUserId);
    }
    if (nextUserId != null && _userId == nextUserId) {
      final loaded = await _repository.load(nextUserId);
      if (_userId == nextUserId && !_disposed) {
        _items = loaded;
        _lastSyncedAt = _oldestUpdatedAt();
        notifyListeners();
      }
    } else if (!_disposed) {
      notifyListeners();
    }
  }

  /// Menambah item atau menggabungkan jumlahnya jika produk sudah ada, tetap
  /// dibatasi stok (KR-03). Mengembalikan pesan kesalahan jika ditolak, atau
  /// `null` jika berhasil.
  Future<String?> addItem(CartItem item) async {
    if (item.stock <= 0) return outOfStockMessage;

    final existingIndex = _items.indexWhere(
      (entry) => entry.productId == item.productId,
    );
    final existingQty = existingIndex >= 0 ? _items[existingIndex].quantity : 0;
    if (existingQty >= item.stock) return maxStockMessage;

    final addedQty = item.quantity < 1 ? 1 : item.quantity;
    final nextQty = min(existingQty + addedQty, item.stock);
    final now = DateTime.now();

    final updated = item.copyWith(
      quantity: nextQty,
      updatedAt: now,
      priceUpdated: false,
      clearStockNotice: true,
      available: true,
    );

    if (existingIndex >= 0) {
      _items[existingIndex] = updated;
    } else {
      _items.add(updated);
    }
    _lastSyncedAt = now;
    await _persist();
    _safeNotify();
    return null;
  }

  /// Mengubah jumlah item dalam batas `1..stock` (KR-03).
  Future<void> updateQuantity(String productId, int quantity) async {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index < 0) return;

    final current = _items[index];
    if (!current.available || current.stock <= 0) return;

    final clamped = quantity.clamp(1, current.stock);
    if (clamped == current.quantity) return;

    _items[index] = current.copyWith(
      quantity: clamped,
      clearStockNotice: clamped < current.stock,
    );
    await _persist();
    _safeNotify();
  }

  Future<void> removeItem(String productId) async {
    final initialLength = _items.length;
    _items.removeWhere((item) => item.productId == productId);
    if (_items.length == initialLength) return;

    if (_items.isEmpty) {
      _refreshError = null;
    }
    await _persist();
    _safeNotify();
  }

  Future<void> removeUnavailableItems() async {
    final initialLength = _items.length;
    _items.removeWhere((item) => item.isUnavailable);
    if (_items.length == initialLength) return;

    if (_items.isEmpty) {
      _refreshError = null;
    }
    await _persist();
    _safeNotify();
  }

  /// Menyegarkan data keranjang dari server sesuai KR-04, KR-05, dan KR-06.
  Future<void> refresh() async {
    if (_items.isEmpty) {
      _refreshError = null;
      _refreshing = false;
      _safeNotify();
      return;
    }

    _refreshing = true;
    _safeNotify();

    // Ambil posisi GPS terbaru tanpa menyimpannya (LK-03).
    final position = await _locationService.currentPosition();
    if (_disposed) return;
    _buyerPosition = position;

    try {
      final ids = _items.map((item) => item.productId).toList();
      final latest = await _repository.fetchLatestProducts(ids);
      if (_disposed) return;

      final now = DateTime.now();
      _items = _items.map((item) => _applySnapshot(item, latest[item.productId], now)).toList();
      _lastSyncedAt = now;
      _refreshError = null;
      await _persist();
    } catch (error) {
      _refreshError = error;
    } finally {
      _refreshing = false;
      _safeNotify();
    }
  }

  CartItem _applySnapshot(
    CartItem item,
    CartProductSnapshot? snapshot,
    DateTime now,
  ) {
    if (snapshot == null) {
      return item.copyWith(
        available: false,
        priceUpdated: false,
        clearStockNotice: true,
        updatedAt: now,
      );
    }

    final priceChanged = snapshot.price != item.price;
    final stock = snapshot.stock;
    int nextQty = item.quantity;
    String? stockNotice;

    if (stock > 0 && item.quantity > stock) {
      nextQty = stock;
      stockNotice = 'Stok tinggal $stock';
    }

    return item.copyWith(
      quantity: nextQty,
      name: snapshot.name,
      photoUrl: snapshot.photoUrl,
      clearPhotoUrl: snapshot.photoUrl == null,
      price: snapshot.price,
      unit: snapshot.unit,
      stock: stock,
      farmerId: snapshot.farmerId,
      farmerName: snapshot.farmerName ?? item.farmerName,
      farmerLat: snapshot.farmerLat,
      farmerLng: snapshot.farmerLng,
      updatedAt: now,
      priceUpdated: priceChanged,
      stockNotice: stockNotice,
      clearStockNotice: stockNotice == null,
      available: true,
    );
  }

  DateTime? _oldestUpdatedAt() {
    if (_items.isEmpty) return null;
    return _items
        .map((item) => item.updatedAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }

  Future<void> _persist() async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.save(userId, _items);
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
