import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/data/product_unit.dart';

import '../models/cart_item.dart';

/// Data produk terbaru dari server untuk penyegaran keranjang (KR-04, KR-05).
typedef CartProductSnapshot = ({
  String name,
  String? photoUrl,
  int price,
  ProductUnit unit,
  int stock,
  String farmerId,
  String? farmerName,
  double? farmerLat,
  double? farmerLng,
});

/// Satu-satunya lapisan akses `shared_preferences` dan Supabase untuk
/// keranjang (ARCHITECTURE 4.1, KR-01, KR-04).
class CartRepository {
  CartRepository(this._client);

  final SupabaseClient _client;

  static const _storageBucket = 'product-photos';
  static String _keyFor(String userId) => 'cart_items_$userId';

  Future<List<CartItem>> load(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFor(userId));
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((entry) => CartItem.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(String userId, List<CartItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.setString(_keyFor(userId), encoded);
  }

  Future<void> clear(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyFor(userId));
  }

  /// Mengambil data terbaru produk aktif dan tidak diarsipkan (RLS 4.5).
  /// Produk yang tidak dikembalikan server dianggap tidak tersedia (KR-05).
  Future<Map<String, CartProductSnapshot>> fetchLatestProducts(
    List<String> productIds,
  ) async {
    if (productIds.isEmpty) return {};

    final rows = await _client
        .from('products')
        .select(
          'id, farmer_id, name, price, unit, stock, photo_paths, '
          'profiles(full_name, pickup_locations(lat, lng))',
        )
        .inFilter('id', productIds)
        .eq('is_active', true)
        .isFilter('archived_at', null);

    final result = <String, CartProductSnapshot>{};
    for (final row in rows as List<dynamic>) {
      final map = row as Map<String, dynamic>;
      final id = map['id'] as String;
      final paths = (map['photo_paths'] as List<dynamic>? ?? [])
          .cast<String>();
      final photoUrl = paths.isEmpty
          ? null
          : _client.storage.from(_storageBucket).getPublicUrl(paths.first);
      final profile = map['profiles'] as Map<String, dynamic>?;
      final pickup = profile?['pickup_locations'] as Map<String, dynamic>?;

      result[id] = (
        name: map['name'] as String,
        photoUrl: photoUrl,
        price: map['price'] as int,
        unit: ProductUnit.values.byName(map['unit'] as String),
        stock: map['stock'] as int,
        farmerId: map['farmer_id'] as String,
        farmerName: profile?['full_name'] as String?,
        farmerLat: (pickup?['lat'] as num?)?.toDouble(),
        farmerLng: (pickup?['lng'] as num?)?.toDouble(),
      );
    }
    return result;
  }
}
