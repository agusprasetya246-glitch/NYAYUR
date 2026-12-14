import 'package:supabase_flutter/supabase_flutter.dart';

import 'category.dart';

/// Membaca daftar kategori tetap (PR-03) dari tabel `categories`.
class CategoryRepository {
  const CategoryRepository(this._client);

  final SupabaseClient _client;

  Future<List<Category>> fetchAll() async {
    final rows = await _client
        .from('categories')
        .select('id, name')
        .order('sort_order', ascending: true);
    return rows.map(Category.fromJson).toList();
  }
}
