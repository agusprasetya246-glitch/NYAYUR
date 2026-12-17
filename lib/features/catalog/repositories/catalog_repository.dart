import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/models/farmer_map_pin.dart';
import 'package:nyayur/features/catalog/models/farmer_store.dart';

/// Repository katalog untuk mengakses RPC `public.get_catalog`,
/// `public.get_farmer_map`, detail produk, profil toko petani, dan URL publik
/// foto di Storage.
class CatalogRepository {
  const CatalogRepository(this._client);

  static const String productPhotosBucket = 'product-photos';
  static const String avatarsBucket = 'avatars';

  final SupabaseClient _client;

  /// Mengambil daftar produk katalog dari RPC `get_catalog`.
  Future<List<CatalogProduct>> fetchCatalog({
    double? lat,
    double? lng,
    String? search,
    int? categoryId,
    int limit = 20,
    int offset = 0,
  }) async {
    final trimmedSearch = search?.trim();
    final normalizedSearch = (trimmedSearch == null || trimmedSearch.isEmpty)
        ? null
        : trimmedSearch;

    final response = await _client.rpc(
      'get_catalog',
      params: <String, dynamic>{
        'lat': lat,
        'lng': lng,
        'search': normalizedSearch,
        'category_id': categoryId,
        'limit': limit,
        'offset': offset,
      },
    );

    final rows = response as List<dynamic>;
    return rows
        .map((row) => CatalogProduct.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// Mengambil detail produk aktif dan tidak diarsipkan (termasuk stok 0 untuk
  /// label "Habis"). Mengembalikan `null` jika tidak tersedia atau petani belum
  /// memiliki lokasi pengambilan (LK-02).
  Future<CatalogProduct?> fetchProductDetail(String productId) async {
    final row = await _client
        .from('products')
        .select(
          'id, farmer_id, name, description, price, unit, unit_note, stock, '
          'photo_paths, created_at, categories(name), '
          'profiles(full_name, avatar_path, pickup_locations(lat, lng))',
        )
        .eq('id', productId)
        .eq('is_active', true)
        .isFilter('archived_at', null)
        .maybeSingle();

    if (row == null) return null;

    final profile = row['profiles'] as Map<String, dynamic>?;
    final rawPickup = profile?['pickup_locations'];
    final hasPickupLocation = switch (rawPickup) {
      Map<String, dynamic>() => true,
      List<dynamic>() => rawPickup.isNotEmpty,
      _ => false,
    };
    if (profile == null || !hasPickupLocation) return null;

    return CatalogProduct.fromDetailJson(row);
  }

  /// Mengambil profil toko petani (S11) beserta lokasi pengambilan (LK-01) dan
  /// seluruh produk aktif yang belum diarsipkan, termasuk produk berstok 0
  /// untuk label "Habis" (PR-06). Mengembalikan `null` jika petani tidak
  /// ditemukan atau belum mengisi lokasi pengambilan (LK-02).
  Future<FarmerStore?> fetchFarmerStore(String farmerId) async {
    final trimmedId = farmerId.trim();
    if (trimmedId.isEmpty) return null;

    final profileRow = await _client
        .from('profiles')
        .select(
          'id, full_name, phone, avatar_path, bio, '
          'pickup_locations(lat, lng, landmark, opening_hours)',
        )
        .eq('id', trimmedId)
        .eq('role', 'farmer')
        .maybeSingle();

    if (profileRow == null) return null;

    final rawPickup = profileRow['pickup_locations'];
    final hasPickupLocation = switch (rawPickup) {
      Map<String, dynamic>() => true,
      List<dynamic>() => rawPickup.isNotEmpty,
      _ => false,
    };
    if (!hasPickupLocation) return null;

    final productRows = await _client
        .from('products')
        .select(
          'id, farmer_id, name, description, price, unit, unit_note, stock, '
          'photo_paths, created_at',
        )
        .eq('farmer_id', trimmedId)
        .eq('is_active', true)
        .isFilter('archived_at', null)
        .order('created_at', ascending: false);

    return FarmerStore.fromJson(profileRow, productRows: productRows);
  }

  /// Mengambil daftar pin petani yang memiliki lokasi pengambilan dan minimal
  /// satu produk tersedia dari RPC `get_farmer_map` (S12).
  Future<List<FarmerMapPin>> fetchFarmerMap({double? lat, double? lng}) async {
    final response = await _client.rpc(
      'get_farmer_map',
      params: <String, dynamic>{'lat': lat, 'lng': lng},
    );

    final rows = response as List<dynamic>;
    return rows
        .map((row) => FarmerMapPin.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// URL publik foto produk pada bucket `product-photos`.
  String? productPhotoUrl(String path) => _publicUrl(productPhotosBucket, path);

  /// URL publik foto profil petani pada bucket `avatars`.
  String? avatarUrl(String? path) {
    if (path == null) return null;
    return _publicUrl(avatarsBucket, path);
  }

  String? _publicUrl(String bucket, String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return _client.storage.from(bucket).getPublicUrl(trimmed);
  }
}
