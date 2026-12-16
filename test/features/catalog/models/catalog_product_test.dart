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

  test('fromDetailJson membaca detail produk lengkap termasuk stok 0', () {
    final product = CatalogProduct.fromDetailJson({
      'id': '5eed0000-0000-4000-8000-000000000004',
      'farmer_id': '11111111-1111-4111-8111-111111111111',
      'name': 'Cabai Rawit',
      'description': 'Pedas, cocok untuk sambal.',
      'price': 8000,
      'unit': 'pack',
      'unit_note': '±100 g',
      'stock': 0,
      'photo_paths': ['seed/cabai-rawit.jpg', 'seed/cabai-2.jpg'],
      'created_at': '2026-12-13T02:00:00Z',
      'categories': {'name': 'Bumbu & Rempah'},
      'profiles': {
        'full_name': 'Made Sutama',
        'avatar_path': 'farmer-1/avatar.jpg',
        'pickup_locations': {'lat': -8.112, 'lng': 115.088},
      },
    });

    expect(product.id, '5eed0000-0000-4000-8000-000000000004');
    expect(product.farmerId, '11111111-1111-4111-8111-111111111111');
    expect(product.farmerName, 'Made Sutama');
    expect(product.farmerAvatarPath, 'farmer-1/avatar.jpg');
    expect(product.farmerLat, -8.112);
    expect(product.farmerLng, 115.088);
    expect(product.name, 'Cabai Rawit');
    expect(product.description, 'Pedas, cocok untuk sambal.');
    expect(product.categoryName, 'Bumbu & Rempah');
    expect(product.price, 8000);
    expect(product.unit, ProductUnit.pack);
    expect(product.unitNote, '±100 g');
    expect(product.stock, 0);
    expect(product.photoPaths, ['seed/cabai-rawit.jpg', 'seed/cabai-2.jpg']);
    expect(product.createdAt, DateTime.utc(2026, 12, 13, 2));
    expect(product.distanceKm, isNull);
  });

  test('fromDetailJson menerima field opsional null dan pickup list', () {
    final product = CatalogProduct.fromDetailJson({
      'id': 'prod-2',
      'farmer_id': 'farmer-2',
      'name': 'Tomat Merah',
      'description': null,
      'price': 12000,
      'unit': 'kg',
      'unit_note': null,
      'stock': 5,
      'photo_paths': ['seed/tomat.jpg'],
      'created_at': '2026-12-13T03:00:00Z',
      'categories': null,
      'profiles': {
        'full_name': 'Ketut Ayu',
        'avatar_path': null,
        'pickup_locations': [
          {'lat': -8, 'lng': 115},
        ],
      },
    });

    expect(product.description, isNull);
    expect(product.unitNote, isNull);
    expect(product.categoryName, isNull);
    expect(product.farmerAvatarPath, isNull);
    expect(product.farmerLat, -8.0);
    expect(product.farmerLng, 115.0);
  });
}
