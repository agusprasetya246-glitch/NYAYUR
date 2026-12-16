import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/user_role.dart';

import '../models/order.dart';
import '../models/price_change.dart';

/// Dilempar ketika server menolak transisi status karena status pesanan sudah
/// berubah (PS-04, ARCHITECTURE 4.4.1).
class OrderStatusChangedException implements Exception {
  const OrderStatusChangedException([
    this.message = 'Status pesanan sudah berubah',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Ringkasan satu pesanan yang berhasil dibuat RPC `place_orders` (PS-01, PS-03).
typedef PlacedOrder = ({String id, String code, String farmerId, int total});

/// Hasil panggilan RPC `place_orders`: salah satu berisi pesanan baru atau
/// daftar perubahan harga/stok/ketersediaan (PS-02).
typedef PlaceOrdersResult = ({
  List<PlacedOrder> orders,
  List<PriceChange> changes,
});

/// Patokan dan jam operasional lokasi pengambilan petani untuk S14 (LK-01).
typedef PickupInfo = ({String landmark, String openingHours});

/// Ringkasan satu pesanan untuk kartu di S15 Daftar Pesanan (PS-03, PS-12).
typedef OrderSummary = ({
  String id,
  String code,
  String otherPartyName,
  int itemCount,
  int total,
  OrderStatus status,
  DateTime createdAt,
});

/// Data lengkap untuk S16 Detail Pesanan beserta kontak pihak lain (AK-05)
/// dan lokasi pengambilan terbaru petani (LK-01).
typedef OrderDetail = ({
  Order order,
  String buyerName,
  String buyerPhone,
  String farmerName,
  String farmerPhone,
  double? pickupLat,
  double? pickupLng,
  String? pickupLandmark,
  String? pickupOpeningHours,
});

/// Satu-satunya lapisan akses Supabase untuk pesanan (ARCHITECTURE 4.1, 4.4.1).
class OrderRepository {
  OrderRepository(this._client);

  final SupabaseClient _client;

  static const int defaultPageSize = 20;
  static const List<String> activeStatuses = ['pending', 'accepted', 'ready'];
  static const List<String> historyStatuses = [
    'completed',
    'rejected',
    'cancelled',
  ];

  /// Membaca patokan dan jam operasional untuk daftar petani di checkout.
  Future<Map<String, PickupInfo>> fetchPickupLocations(
    List<String> farmerIds,
  ) async {
    if (farmerIds.isEmpty) return {};

    final rows = await _client
        .from('pickup_locations')
        .select('farmer_id, landmark, opening_hours')
        .inFilter('farmer_id', farmerIds);

    final result = <String, PickupInfo>{};
    for (final row in rows as List<dynamic>) {
      final map = row as Map<String, dynamic>;
      result[map['farmer_id'] as String] = (
        landmark: map['landmark'] as String,
        openingHours: map['opening_hours'] as String,
      );
    }
    return result;
  }

  /// Membaca daftar pesanan sesuai peran dan tab Aktif/Riwayat (PS-12),
  /// diurutkan dari yang terbaru dengan paginasi 20 pesanan sekali muat.
  Future<List<OrderSummary>> fetchOrders({
    required UserRole role,
    required bool activeOnly,
    int limit = defaultPageSize,
    int offset = 0,
  }) async {
    final otherPartySelect = role == UserRole.buyer
        ? 'farmer:profiles!farmer_id(full_name)'
        : 'buyer:profiles!buyer_id(full_name)';
    final statuses = activeOnly ? activeStatuses : historyStatuses;

    final rows = await _client
        .from('orders')
        .select(
          'id, code, total, status, created_at, '
          '$otherPartySelect, '
          'order_items(quantity)',
        )
        .inFilter('status', statuses)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    return (rows as List<dynamic>)
        .map((row) => parseOrderSummary(row as Map<String, dynamic>, role))
        .toList();
  }

  /// Membaca detail lengkap satu pesanan beserta item, kontak pihak lain
  /// (AK-05), dan lokasi pengambilan terbaru petani (LK-01).
  Future<OrderDetail> fetchOrderDetail(String orderId) async {
    final row = await _client
        .from('orders')
        .select(
          'id, code, buyer_id, farmer_id, status, note, total, reason, '
          'cancelled_by, created_at, accepted_at, ready_at, completed_at, '
          'cancelled_at, '
          'buyer:profiles!buyer_id(full_name, phone), '
          'farmer:profiles!farmer_id(full_name, phone, '
          'pickup_locations(lat, lng, landmark, opening_hours)), '
          'order_items(id, order_id, product_id, product_name, unit, price, '
          'quantity, subtotal)',
        )
        .eq('id', orderId)
        .single();

    return parseOrderDetail(row);
  }

  /// Memanggil RPC `update_order_status(order_id, status, reason)` (PS-04, PS-05).
  Future<void> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
    String? reason,
  }) async {
    try {
      await _client.rpc(
        'update_order_status',
        params: {
          'order_id': orderId,
          'status': newStatus.name,
          'reason': reason?.trim(),
        },
      );
    } on PostgrestException catch (error) {
      if (error.message.contains('Status pesanan sudah berubah')) {
        throw const OrderStatusChangedException();
      }
      rethrow;
    }
  }

  /// Mengubah baris JSON hasil query `orders` menjadi [OrderSummary].
  static OrderSummary parseOrderSummary(
    Map<String, dynamic> map,
    UserRole role,
  ) {
    final otherKey = role == UserRole.buyer ? 'farmer' : 'buyer';
    final otherProfile = map[otherKey] as Map<String, dynamic>?;
    final rawItems = map['order_items'] as List<dynamic>? ?? const [];
    final itemCount = rawItems.fold<int>(
      0,
      (sum, item) => sum + ((item as Map<String, dynamic>)['quantity'] as int),
    );

    return (
      id: map['id'] as String,
      code: map['code'] as String,
      otherPartyName: otherProfile?['full_name'] as String? ?? '-',
      itemCount: itemCount,
      total: map['total'] as int,
      status: OrderStatus.values.byName(map['status'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// Mengubah baris JSON hasil query detail menjadi [OrderDetail].
  static OrderDetail parseOrderDetail(Map<String, dynamic> map) {
    final buyer = map['buyer'] as Map<String, dynamic>?;
    final farmer = map['farmer'] as Map<String, dynamic>?;
    final pickup = farmer?['pickup_locations'] as Map<String, dynamic>?;

    return (
      order: Order.fromJson(map),
      buyerName: buyer?['full_name'] as String? ?? '-',
      buyerPhone: buyer?['phone'] as String? ?? '',
      farmerName: farmer?['full_name'] as String? ?? '-',
      farmerPhone: farmer?['phone'] as String? ?? '',
      pickupLat: (pickup?['lat'] as num?)?.toDouble(),
      pickupLng: (pickup?['lng'] as num?)?.toDouble(),
      pickupLandmark: pickup?['landmark'] as String?,
      pickupOpeningHours: pickup?['opening_hours'] as String?,
    );
  }

  /// Memanggil RPC `place_orders(items, notes)` dalam satu transaksi database.
  Future<PlaceOrdersResult> placeOrders({
    required List<Map<String, dynamic>> items,
    required Map<String, String> notes,
  }) async {
    final response = await _client.rpc(
      'place_orders',
      params: {'items': items, 'notes': notes},
    );
    final data = response as Map<String, dynamic>;

    final rawChanges = data['changes'] as List<dynamic>?;
    if (rawChanges != null && rawChanges.isNotEmpty) {
      return (
        orders: const <PlacedOrder>[],
        changes: rawChanges
            .map((e) => PriceChange.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }

    final rawOrders = data['orders'] as List<dynamic>? ?? const [];
    final orders = rawOrders.map((e) {
      final map = e as Map<String, dynamic>;
      return (
        id: map['id'] as String,
        code: map['code'] as String,
        farmerId: map['farmer_id'] as String,
        total: map['total'] as int,
      );
    }).toList();

    return (orders: orders, changes: const <PriceChange>[]);
  }
}
