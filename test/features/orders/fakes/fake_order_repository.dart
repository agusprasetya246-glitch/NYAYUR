import 'dart:async';

import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/orders/models/order.dart';
import 'package:nyayur/features/orders/models/order_item.dart';
import 'package:nyayur/features/orders/models/price_change.dart';
import 'package:nyayur/features/orders/repositories/order_repository.dart';

OrderSummary sampleOrderSummary({
  String id = 'o1',
  String code = 'NYR-7K3Q2M',
  String otherPartyName = 'Pak Made',
  int itemCount = 3,
  int total = 15000,
  OrderStatus status = OrderStatus.pending,
  DateTime? createdAt,
}) => (
  id: id,
  code: code,
  otherPartyName: otherPartyName,
  itemCount: itemCount,
  total: total,
  status: status,
  createdAt: createdAt ?? DateTime(2026, 12, 15, 8, 30),
);

OrderDetail sampleOrderDetail({
  String id = 'o1',
  String code = 'NYR-7K3Q2M',
  OrderStatus status = OrderStatus.pending,
  String? note = 'Saya ambil sore',
  String? reason,
  DateTime? readyAt,
  double? pickupLat,
  double? pickupLng,
}) => (
  order: Order(
    id: id,
    code: code,
    buyerId: 'b1',
    farmerId: 'f1',
    status: status,
    note: note,
    total: 15000,
    reason: reason,
    createdAt: DateTime(2026, 12, 15, 8, 0),
    acceptedAt:
        status == OrderStatus.accepted ||
            status == OrderStatus.ready ||
            status == OrderStatus.completed
        ? DateTime(2026, 12, 15, 8, 15)
        : null,
    readyAt: readyAt ??
        (status == OrderStatus.ready || status == OrderStatus.completed
            ? DateTime(2026, 12, 15, 9, 0)
            : null),
    completedAt: status == OrderStatus.completed
        ? DateTime(2026, 12, 15, 11, 0)
        : null,
    cancelledAt: status == OrderStatus.rejected || status == OrderStatus.cancelled
        ? DateTime(2026, 12, 15, 8, 30)
        : null,
    items: const [
      OrderItem(
        id: 'oi1',
        orderId: 'o1',
        productId: 'p1',
        productName: 'Bayam Hijau',
        unit: ProductUnit.ikat,
        price: 5000,
        quantity: 3,
        subtotal: 15000,
      ),
    ],
  ),
  buyerName: 'Ibu Sari',
  buyerPhone: '081234567890',
  farmerName: 'Pak Made',
  farmerPhone: '081298765432',
  pickupLat: pickupLat,
  pickupLng: pickupLng,
  pickupLandmark: 'Depan Balai Desa',
  pickupOpeningHours: 'Setiap hari 07.00-17.00',
);

class FakeOrderRepository implements OrderRepository {
  FakeOrderRepository({
    Map<String, PickupInfo>? pickupLocations,
    List<PlaceOrdersResult>? placeOrderResults,
    List<OrderSummary>? activeOrders,
    List<OrderSummary>? historyOrders,
    OrderDetail? orderDetail,
  }) : pickupLocations = pickupLocations ?? {},
       placeOrderResults = List.of(placeOrderResults ?? const []),
       activeOrders = List.of(activeOrders ?? const []),
       historyOrders = List.of(historyOrders ?? const []),
       orderDetail = orderDetail ?? sampleOrderDetail();

  Map<String, PickupInfo> pickupLocations;
  List<PlaceOrdersResult> placeOrderResults;
  List<OrderSummary> activeOrders;
  List<OrderSummary> historyOrders;
  OrderDetail orderDetail;

  Object? pickupError;
  Object? placeOrderError;
  Object? fetchOrdersError;
  Object? fetchDetailError;
  Object? updateStatusError;
  Completer<void>? placeOrderGate;
  Completer<void>? fetchOrdersGate;
  Completer<void>? fetchDetailGate;

  List<Map<String, dynamic>>? lastItems;
  Map<String, String>? lastNotes;
  int placeOrdersCallCount = 0;

  UserRole? lastFetchRole;
  bool? lastFetchActiveOnly;
  int? lastFetchLimit;
  int? lastFetchOffset;

  int fetchDetailCallCount = 0;
  OrderStatus? lastUpdatedStatus;
  String? lastUpdatedReason;

  @override
  Future<Map<String, PickupInfo>> fetchPickupLocations(
    List<String> farmerIds,
  ) async {
    if (pickupError != null) throw pickupError!;
    return {
      for (final id in farmerIds)
        if (pickupLocations.containsKey(id)) id: pickupLocations[id]!,
    };
  }

  @override
  Future<List<OrderSummary>> fetchOrders({
    required UserRole role,
    required bool activeOnly,
    int limit = OrderRepository.defaultPageSize,
    int offset = 0,
  }) async {
    lastFetchRole = role;
    lastFetchActiveOnly = activeOnly;
    lastFetchLimit = limit;
    lastFetchOffset = offset;
    if (fetchOrdersGate != null) {
      await fetchOrdersGate!.future;
    }
    if (fetchOrdersError != null) throw fetchOrdersError!;
    final source = activeOnly ? activeOrders : historyOrders;
    final sorted = List.of(source)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (offset >= sorted.length) return const [];
    final end = (offset + limit).clamp(0, sorted.length);
    return sorted.sublist(offset, end);
  }

  @override
  Future<OrderDetail> fetchOrderDetail(String orderId) async {
    fetchDetailCallCount++;
    if (fetchDetailGate != null) {
      await fetchDetailGate!.future;
    }
    if (fetchDetailError != null) throw fetchDetailError!;
    return orderDetail;
  }

  @override
  Future<void> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
    String? reason,
  }) async {
    lastUpdatedStatus = newStatus;
    lastUpdatedReason = reason;
    if (updateStatusError != null) throw updateStatusError!;
    orderDetail = sampleOrderDetail(
      id: orderDetail.order.id,
      code: orderDetail.order.code,
      status: newStatus,
      reason: reason,
    );
  }

  @override
  Future<PlaceOrdersResult> placeOrders({
    required List<Map<String, dynamic>> items,
    required Map<String, String> notes,
  }) async {
    placeOrdersCallCount++;
    lastItems = items;
    lastNotes = notes;
    if (placeOrderGate != null) {
      await placeOrderGate!.future;
    }
    if (placeOrderError != null) throw placeOrderError!;
    if (placeOrderResults.isNotEmpty) {
      return placeOrderResults.removeAt(0);
    }
    return (orders: const <PlacedOrder>[], changes: const <PriceChange>[]);
  }
}
