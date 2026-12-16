import 'dart:async';

import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/user_role.dart';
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

class FakeOrderRepository implements OrderRepository {
  FakeOrderRepository({
    Map<String, PickupInfo>? pickupLocations,
    List<PlaceOrdersResult>? placeOrderResults,
    List<OrderSummary>? activeOrders,
    List<OrderSummary>? historyOrders,
  }) : pickupLocations = pickupLocations ?? {},
       placeOrderResults = List.of(placeOrderResults ?? const []),
       activeOrders = List.of(activeOrders ?? const []),
       historyOrders = List.of(historyOrders ?? const []);

  Map<String, PickupInfo> pickupLocations;
  List<PlaceOrdersResult> placeOrderResults;
  List<OrderSummary> activeOrders;
  List<OrderSummary> historyOrders;
  Object? pickupError;
  Object? placeOrderError;
  Object? fetchOrdersError;
  Completer<void>? placeOrderGate;
  Completer<void>? fetchOrdersGate;

  List<Map<String, dynamic>>? lastItems;
  Map<String, String>? lastNotes;
  int placeOrdersCallCount = 0;

  UserRole? lastFetchRole;
  bool? lastFetchActiveOnly;
  int? lastFetchLimit;
  int? lastFetchOffset;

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
