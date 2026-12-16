import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/features/catalog/models/catalog_product.dart';

/// Repository katalog untuk mengakses RPC `public.get_catalog`.
class CatalogRepository {
  const CatalogRepository(this._client);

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
}
