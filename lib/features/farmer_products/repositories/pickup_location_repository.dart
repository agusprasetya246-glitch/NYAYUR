import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pickup_location.dart';

/// Mengakses tabel `pickup_locations` milik petani aktif (ARCHITECTURE 4.3, 5.1).
class PickupLocationRepository {
  const PickupLocationRepository(this._client);

  final SupabaseClient _client;

  Future<PickupLocation?> fetch(String farmerId) async {
    final row = await _client
        .from('pickup_locations')
        .select('farmer_id, lat, lng, landmark, opening_hours')
        .eq('farmer_id', farmerId)
        .maybeSingle();
    return row == null ? null : PickupLocation.fromJson(row);
  }

  Future<PickupLocation> save(PickupLocation location) async {
    final landmark = location.landmark.trim();
    final openingHours = location.openingHours.trim();
    final row = await _client
        .from('pickup_locations')
        .upsert({
          'farmer_id': location.farmerId,
          'lat': location.lat,
          'lng': location.lng,
          'landmark': landmark,
          'opening_hours': openingHours,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select('farmer_id, lat, lng, landmark, opening_hours')
        .single();
    return PickupLocation.fromJson(row);
  }
}
