import 'dart:async';

import 'package:nyayur/features/farmer_products/models/pickup_location.dart';
import 'package:nyayur/features/farmer_products/repositories/pickup_location_repository.dart';

/// Tabel `pickup_locations` tiruan untuk unit dan widget test.
class FakePickupLocationRepository implements PickupLocationRepository {
  FakePickupLocationRepository([this.stored]);

  PickupLocation? stored;
  Object? fetchError;
  Object? saveError;
  Completer<void>? fetchGate;
  Completer<void>? saveGate;
  var fetchCount = 0;
  var saveCount = 0;

  @override
  Future<PickupLocation?> fetch(String farmerId) async {
    fetchCount++;
    await fetchGate?.future;
    if (fetchError case final error?) throw error;
    return stored?.farmerId == farmerId ? stored : null;
  }

  @override
  Future<PickupLocation> save(PickupLocation location) async {
    saveCount++;
    await saveGate?.future;
    if (saveError case final error?) throw error;
    stored = location;
    return location;
  }
}
