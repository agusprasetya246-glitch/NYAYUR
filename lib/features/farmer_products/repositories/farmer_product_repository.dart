import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/farmer_product.dart';

/// Membaca halaman produk petani aktif dan URL foto publiknya.
class FarmerProductRepository {
  const FarmerProductRepository(this._client);

  static const pageSize = 20;

  final SupabaseClient _client;

  Future<List<FarmerProduct>> fetchPage({
    required String farmerId,
    required int offset,
  }) async {
    final rows = await _client
        .from('products')
        .select(
          'id, farmer_id, category_id, name, description, price, unit, '
          'unit_note, stock, photo_paths, is_active, created_at',
        )
        .eq('farmer_id', farmerId)
        .isFilter('archived_at', null)
        .order('created_at', ascending: false)
        .range(offset, offset + pageSize - 1);

    return rows.map((row) {
      final paths = (row['photo_paths'] as List<dynamic>).cast<String>();
      final urls = paths
          .map(
            (path) => _client.storage.from('product-photos').getPublicUrl(path),
          )
          .toList();
      return FarmerProduct.fromJson(row, photoUrls: urls);
    }).toList();
  }
}
