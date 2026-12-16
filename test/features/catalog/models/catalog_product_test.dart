import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';

void main() {
  Map<String, dynamic> baseJson({
    String? farmerAvatarPath = 'farmer-1/avatar.jpg',
    Object farmerLat = -8.112,
    Object farmerLng = 115.088,
    String unit = 'ikat',
    String? unitNote = '±250 g',
    Object? distanceKm = 1.45,
  }) {
    return {
      'id': '5eed0000-0000-4000-8000-000000000001',
      'farmer_id': '11111111-1111-4111-8111-111111111111',
      'farmer_name': 'Made Sutama',
      'farmer_avatar_path': farmerAvatarPath,
      'farmer_lat': farmerLat,
      'farmer_lng': farmerLng,
      'name': 'Bayam Hijau',
      'price': 3000,
      'unit': unit,
      'unit_note': unitNote,
      'stock': 25,
      'photo_paths': ['seed/bayam.jpg', 'seed/bayam-2.jpg'],
      'created_at': '2026-12-13T01:30:00Z',
      'distance_km': distanceKm,
    };
  }

  test('konstruktor menyimpan seluruh field dengan benar', () {
    final createdAt = DateTime.utc(2026, 12, 13, 1, 30);
    final product = CatalogProduct(
      id: 'prod-1',
      farmerId: 'farmer-1',
      farmerName: 'Made Sutama',
      farmerAvatarPath: 'farmer-1/avatar.jpg',
      farmerLat: -8.112,
      farmerLng: 115.088,
      name: 'Bayam Hijau',
      price: 3000,
      unit: ProductUnit.ikat,
      unitNote: '±250 g',
      stock: 25,
      photoPaths: const ['seed/bayam.jpg'],
      createdAt: createdAt,
      distanceKm: 1.45,
    );

    expect(product.id, 'prod-1');
    expect(product.farmerId, 'farmer-1');
    expect(product.farmerName, 'Made Sutama');
    expect(product.farmerAvatarPath, 'farmer-1/avatar.jpg');
    expect(product.farmerLat, -8.112);
    expect(product.farmerLng, 115.088);
    expect(product.name, 'Bayam Hijau');
    expect(product.price, 3000);
    expect(product.unit, ProductUnit.ikat);
    expect(product.unitNote, '±250 g');
    expect(product.stock, 25);
    expect(product.photoPaths, ['seed/bayam.jpg']);
    expect(product.createdAt, createdAt);
    expect(product.distanceKm, 1.45);
  });

  test('fromJson membaca seluruh field lengkap termasuk DateTime', () {
    final product = CatalogProduct.fromJson(baseJson());

    expect(product.id, '5eed0000-0000-4000-8000-000000000001');
    expect(product.farmerId, '11111111-1111-4111-8111-111111111111');
    expect(product.farmerName, 'Made Sutama');
    expect(product.farmerAvatarPath, 'farmer-1/avatar.jpg');
    expect(product.farmerLat, -8.112);
    expect(product.farmerLng, 115.088);
    expect(product.name, 'Bayam Hijau');
    expect(product.price, 3000);
    expect(product.unit, ProductUnit.ikat);
    expect(product.unitNote, '±250 g');
    expect(product.stock, 25);
    expect(product.photoPaths, ['seed/bayam.jpg', 'seed/bayam-2.jpg']);
    expect(product.createdAt, DateTime.utc(2026, 12, 13, 1, 30));
    expect(product.distanceKm, 1.45);
  });

  test('fromJson menerima field nullable bernilai null dan angka bulat', () {
    final product = CatalogProduct.fromJson(
      baseJson(
        farmerAvatarPath: null,
        farmerLat: -8,
        farmerLng: 115,
        unitNote: null,
        distanceKm: null,
      ),
    );

    expect(product.farmerAvatarPath, isNull);
    expect(product.unitNote, isNull);
    expect(product.distanceKm, isNull);
    expect(product.farmerLat, -8.0);
    expect(product.farmerLng, 115.0);

    final zeroDistance = CatalogProduct.fromJson(baseJson(distanceKm: 0));
    expect(zeroDistance.distanceKm, 0.0);
  });

  test('fromJson mem-parsing semua nilai enum ProductUnit', () {
    for (final unit in ProductUnit.values) {
      final product = CatalogProduct.fromJson(baseJson(unit: unit.name));
      expect(product.unit, unit);
    }

    expect(
      () => CatalogProduct.fromJson(baseJson(unit: 'gram')),
      throwsArgumentError,
    );
  });
}
