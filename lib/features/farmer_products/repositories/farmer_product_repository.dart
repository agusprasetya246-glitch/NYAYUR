import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'package:nyayur/core/data/product_unit.dart';

import '../models/farmer_product.dart';
import '../models/product_form_photo.dart';

/// Membaca dan menyimpan produk petani, termasuk foto di Storage.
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

  Future<FarmerProduct> fetchById(String productId) async {
    final row = await _client
        .from('products')
        .select(
          'id, farmer_id, category_id, name, description, price, unit, '
          'unit_note, stock, photo_paths, is_active, created_at',
        )
        .eq('id', productId)
        .isFilter('archived_at', null)
        .single();
    final paths = (row['photo_paths'] as List<dynamic>).cast<String>();
    final urls = paths
        .map(
          (path) => _client.storage.from('product-photos').getPublicUrl(path),
        )
        .toList();
    return FarmerProduct.fromJson(row, photoUrls: urls);
  }

  Future<void> save({
    required String farmerId,
    required String productId,
    required bool isNew,
    required int categoryId,
    required String name,
    required String? description,
    required int price,
    required ProductUnit unit,
    required String? unitNote,
    required int stock,
    required bool isActive,
    required List<ProductFormPhoto> photos,
    required List<String> removedPhotoPaths,
  }) async {
    final uploadedPaths = <String>[];
    final photoPaths = <String>[];

    try {
      for (final photo in photos) {
        final path = photo.path;
        if (path != null) {
          photoPaths.add(path);
          continue;
        }

        final bytes = photo.bytes!;
        final newPath = '$farmerId/$productId/${const Uuid().v4()}.jpg';
        await _client.storage
            .from('product-photos')
            .uploadBinary(
              newPath,
              bytes,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
        uploadedPaths.add(newPath);
        photoPaths.add(newPath);
      }
    } catch (_) {
      if (uploadedPaths.isNotEmpty) {
        await _client.storage.from('product-photos').remove(uploadedPaths);
      }
      rethrow;
    }

    final values = {
      'category_id': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'unit': unit.name,
      'unit_note': unitNote,
      'stock': stock,
      'photo_paths': photoPaths,
      'is_active': isActive,
    };

    try {
      if (isNew) {
        await _client.from('products').insert({
          'id': productId,
          'farmer_id': farmerId,
          ...values,
        });
      } else {
        await _client
            .from('products')
            .update(values)
            .eq('id', productId)
            .eq('farmer_id', farmerId)
            .isFilter('archived_at', null);
      }
    } catch (_) {
      if (uploadedPaths.isNotEmpty) {
        await _client.storage.from('product-photos').remove(uploadedPaths);
      }
      rethrow;
    }

    if (removedPhotoPaths.isNotEmpty) {
      await _client.storage.from('product-photos').remove(removedPhotoPaths);
    }
  }
}
