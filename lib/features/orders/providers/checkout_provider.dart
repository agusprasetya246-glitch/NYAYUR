import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/utils/formatters.dart';
import 'package:nyayur/core/utils/network_error.dart';
import 'package:nyayur/core/utils/validators.dart';

import '../models/cart_item.dart';
import '../models/price_change.dart';
import '../repositories/order_repository.dart';
import 'cart_provider.dart';

/// State S14 Checkout (PS-01, PS-02, PS-03, PS-08, PS-09, KR-04, KR-07, KR-08).
class CheckoutProvider extends ChangeNotifier {
  CheckoutProvider(this._orderRepository, this._cartProvider);

  final OrderRepository _orderRepository;
  final CartProvider _cartProvider;

  bool _loading = false;
  bool _submitting = false;
  Object? _error;
  String? _errorMessage;
  Map<String, PickupInfo> _pickupLocations = {};
  Map<String, String> _farmerNames = {};
  final Map<String, String> _notes = {};
  final Map<String, String?> _noteErrors = {};
  List<PlacedOrder> _placedOrders = const [];
  List<PriceChange> _pendingChanges = const [];
  List<String> _changeMessages = const [];
  List<String> _removedUnavailableNames = const [];
  bool _disposed = false;

  bool get loading => _loading;
  bool get submitting => _submitting;
  Object? get error => _error;
  String? get errorMessage => _errorMessage;
  List<PlacedOrder> get placedOrders => List.unmodifiable(_placedOrders);
  List<PriceChange> get pendingChanges => List.unmodifiable(_pendingChanges);
  List<String> get changeMessages => List.unmodifiable(_changeMessages);
  List<String> get removedUnavailableNames =>
      List.unmodifiable(_removedUnavailableNames);

  bool get hasSuccess => _placedOrders.isNotEmpty;
  bool get hasPendingChanges => _pendingChanges.isNotEmpty;

  /// Item di keranjang yang memenuhi syarat untuk di-checkout.
  List<CartItem> get checkoutItems =>
      _cartProvider.items.where((item) => item.canCheckout).toList();

  /// Item aktif dikelompokkan berdasarkan `farmerId` (satu pesanan per petani).
  Map<String, List<CartItem>> get groupedByFarmer {
    final grouped = <String, List<CartItem>>{};
    for (final item in checkoutItems) {
      grouped.putIfAbsent(item.farmerId, () => []).add(item);
    }
    return grouped;
  }

  int get farmerCount => groupedByFarmer.length;

  int get totalAmount =>
      checkoutItems.fold(0, (sum, item) => sum + item.subtotal);

  PickupInfo? pickupFor(String farmerId) => _pickupLocations[farmerId];

  String farmerNameFor(String farmerId) => _farmerNames[farmerId] ?? 'Petani';

  String noteFor(String farmerId) => _notes[farmerId] ?? '';

  String? noteErrorFor(String farmerId) => _noteErrors[farmerId];

  double? distanceFor(CartItem item) => _cartProvider.distanceToFarmer(item);

  /// Dipanggil saat S14 dibuka: menyegarkan keranjang (KR-04), mengeluarkan
  /// item tidak tersedia otomatis, dan memuat lokasi pengambilan petani.
  Future<void> prepare() async {
    _loading = true;
    _error = null;
    _errorMessage = null;
    _placedOrders = const [];
    _pendingChanges = const [];
    _changeMessages = const [];
    _removedUnavailableNames = const [];
    _notes.clear();
    _noteErrors.clear();
    _safeNotify();

    await _cartProvider.refresh();
    if (_disposed) return;

    if (_cartProvider.refreshFailed) {
      _error = _cartProvider.refreshError;
      _errorMessage = _messageFor(_cartProvider.refreshError!);
      _loading = false;
      _safeNotify();
      return;
    }

    await _removeUnavailableItemsAndRecord();
    if (_disposed) return;

    _captureFarmerNames();
    final farmerIds = groupedByFarmer.keys.toList();
    if (farmerIds.isNotEmpty) {
      try {
        _pickupLocations = await _orderRepository.fetchPickupLocations(
          farmerIds,
        );
      } catch (error) {
        // Lokasi pengambilan membantu informasi; error jaringan saat memuatnya
        // tidak langsung menghapus isi keranjang.
        _error = error;
        _errorMessage = _messageFor(error);
      }
    } else {
      _pickupLocations = {};
    }

    _loading = false;
    _safeNotify();
  }

  void setNote(String farmerId, String value) {
    _notes[farmerId] = value;
    _noteErrors[farmerId] = validateNote(value);
    _safeNotify();
  }

  bool validateNotes() {
    var valid = true;
    for (final farmerId in groupedByFarmer.keys) {
      final error = validateNote(_notes[farmerId]);
      _noteErrors[farmerId] = error;
      if (error != null) valid = false;
    }
    _safeNotify();
    return valid;
  }

  void dismissChanges() {
    _pendingChanges = const [];
    _changeMessages = const [];
    _safeNotify();
  }

  /// Mengirim pesanan melalui RPC `place_orders` (PS-01, PS-02, KR-07, KR-08).
  Future<void> submit() async {
    if (_submitting) return;
    final itemsToOrder = checkoutItems;
    if (itemsToOrder.isEmpty) return;

    if (!validateNotes()) return;

    _submitting = true;
    _error = null;
    _errorMessage = null;
    _safeNotify();

    _captureFarmerNames();

    final itemsPayload = [
      for (final item in itemsToOrder)
        {
          'product_id': item.productId,
          'quantity': item.quantity,
          'price': item.price,
        },
    ];

    final notesPayload = <String, String>{};
    for (final farmerId in groupedByFarmer.keys) {
      final trimmed = (_notes[farmerId] ?? '').trim();
      if (trimmed.isNotEmpty) {
        notesPayload[farmerId] = trimmed;
      }
    }

    final previousById = {
      for (final item in itemsToOrder) item.productId: item,
    };

    try {
      final result = await _orderRepository.placeOrders(
        items: itemsPayload,
        notes: notesPayload,
      );
      if (_disposed) return;

      if (result.changes.isNotEmpty) {
        final messages = _buildChangeMessages(result.changes, previousById);
        await _cartProvider.refresh();
        if (_disposed) return;
        await _removeUnavailableItemsAndRecord();
        if (_disposed) return;
        _pendingChanges = result.changes;
        _changeMessages = messages;
        return;
      }

      _placedOrders = result.orders;
      for (final item in itemsToOrder) {
        await _cartProvider.removeItem(item.productId);
      }
    } catch (error) {
      _error = error;
      _errorMessage = _messageFor(error);
    } finally {
      _submitting = false;
      _safeNotify();
    }
  }

  /// Dipanggil saat pembeli menekan **Lanjutkan** pada dialog PS-02.
  Future<void> continueAfterChanges() async {
    _pendingChanges = const [];
    _changeMessages = const [];
    _safeNotify();

    if (checkoutItems.isEmpty) return;
    await submit();
  }

  Future<void> _removeUnavailableItemsAndRecord() async {
    final unavailable = _cartProvider.items
        .where((item) => item.isUnavailable)
        .toList();
    if (unavailable.isEmpty) return;

    final names = unavailable.map((item) => item.name).toList();
    await _cartProvider.removeUnavailableItems();
    _removedUnavailableNames = [..._removedUnavailableNames, ...names];
  }

  void _captureFarmerNames() {
    final updated = Map<String, String>.from(_farmerNames);
    for (final entry in groupedByFarmer.entries) {
      updated[entry.key] = entry.value.first.farmerName;
    }
    _farmerNames = updated;
  }

  static List<String> _buildChangeMessages(
    List<PriceChange> changes,
    Map<String, CartItem> previousById,
  ) {
    final messages = <String>[];
    for (final change in changes) {
      final previous = previousById[change.productId];
      final name = change.name ?? previous?.name ?? 'Produk';

      if (!change.available) {
        messages.add('$name tidak tersedia dan dikeluarkan dari keranjang.');
        continue;
      }

      if (change.price != null &&
          previous != null &&
          change.price != previous.price) {
        messages.add(
          'Harga $name berubah dari ${formatRupiah(previous.price)} '
          'menjadi ${formatRupiah(change.price!)}.',
        );
      }

      final stock = change.stock;
      if (stock != null && stock == 0) {
        messages.add('Stok $name sudah habis.');
      } else if (stock != null && previous != null && previous.quantity > stock) {
        messages.add('Stok $name tinggal $stock.');
      }
    }

    if (messages.isEmpty) {
      messages.add('Beberapa produk mengalami perubahan harga atau stok.');
    }
    return messages;
  }

  static String _messageFor(Object error) => switch (error) {
    _ when isNetworkError(error) =>
      'Tidak ada koneksi internet. Keranjang tetap aman.',
    PostgrestException(:final message) when message.trim().isNotEmpty =>
      message,
    _ => 'Gagal membuat pesanan. Silakan coba lagi.',
  };

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
