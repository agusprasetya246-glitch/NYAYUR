import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/price_change.dart';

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

/// Satu-satunya lapisan akses Supabase untuk pesanan (ARCHITECTURE 4.1, 4.4.1).
class OrderRepository {
  OrderRepository(this._client);

  final SupabaseClient _client;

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
