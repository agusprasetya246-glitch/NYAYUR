import 'dart:async';

import 'package:nyayur/features/orders/models/price_change.dart';
import 'package:nyayur/features/orders/repositories/order_repository.dart';

class FakeOrderRepository implements OrderRepository {
  FakeOrderRepository({
    Map<String, PickupInfo>? pickupLocations,
    List<PlaceOrdersResult>? placeOrderResults,
  }) : pickupLocations = pickupLocations ?? {},
       placeOrderResults = List.of(placeOrderResults ?? const []);

  Map<String, PickupInfo> pickupLocations;
  List<PlaceOrdersResult> placeOrderResults;
  Object? pickupError;
  Object? placeOrderError;
  Completer<void>? placeOrderGate;

  List<Map<String, dynamic>>? lastItems;
  Map<String, String>? lastNotes;
  int placeOrdersCallCount = 0;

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
