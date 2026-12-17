import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/models/farmer_store.dart';

void main() {
  Map<String, dynamic> sampleProfileJson({
    String? avatarPath = 'farmer-1/avatar.jpg',
    String? bio = 'Sayur segar langsung dari kebun keluarga.',
    Object? pickupLocations = const {
      'lat': -8.112,
      'lng': 115.088,
      'landmark': 'Kebun sayur di samping balai banjar',
      'opening_hours': 'Setiap hari 07.00–17.00',
    },
    List<Map<String, dynamic>>? embeddedProducts,
  }) {
    return {
      'id': '11111111-1111-4111-8111-111111111111',
      'full_name': 'Made Sutama',
      'phone': '081234567801',
      'avatar_path': avatarPath,
      'bio': bio,
      'pickup_locations': pickupLocations,
      'products': ?embeddedProducts,
    };
  }

  Map<String, dynamic> sampleProductRow({
    String id = '5eed0000-0000-4000-8000-000000000001',
    String name = 'Bayam Hijau',
    int price = 3000,
    String unit = 'ikat',
    String? unitNote = '±250 g',
    int stock = 25,
    String? description = 'Dipetik pagi hari.',
  }) {
    return {
      'id': id,
      'farmer_id': '11111111-1111-4111-8111-111111111111',
      'name': name,
      'description': description,
      'price': price,
      'unit': unit,
      'unit_note': unitNote,
      'stock': stock,
      'photo_paths': ['seed/bayam.jpg'],
      'created_at': '2026-12-13T01:30:00Z',
    };
  }

  test('konstruktor menyimpan field profil toko dan koordinat position', () {
    const store = FarmerStore(
      id: 'farmer-1',
      fullName: 'Made Sutama',
      phone: '081234567801',
      avatarPath: 'farmer-1/avatar.jpg',
      bio: 'Kebun organik Buleleng.',
      lat: -8.112,
      lng: 115.088,
      landmark: 'Samping balai banjar',
      openingHours: 'Setiap hari 07.00–17.00',
    );

    expect(store.id, 'farmer-1');
    expect(store.fullName, 'Made Sutama');
    expect(store.phone, '081234567801');
    expect(store.avatarPath, 'farmer-1/avatar.jpg');
    expect(store.bio, 'Kebun organik Buleleng.');
    expect(store.lat, -8.112);
    expect(store.lng, 115.088);
    expect(store.position, const LatLng(-8.112, 115.088));
    expect(store.landmark, 'Samping balai banjar');
    expect(store.openingHours, 'Setiap hari 07.00–17.00');
    expect(store.products, isEmpty);
  });

  test('fromJson memetakan profil petani, lokasi, dan daftar produk termasuk stok 0', () {
    final store = FarmerStore.fromJson(
      sampleProfileJson(),
      productRows: [
        sampleProductRow(),
        sampleProductRow(
          id: '5eed0000-0000-4000-8000-000000000004',
          name: 'Cabai Rawit',
          price: 8000,
          unit: 'pack',
          unitNote: '±100 g',
          stock: 0,
        ),
      ],
    );

    expect(store.id, '11111111-1111-4111-8111-111111111111');
    expect(store.fullName, 'Made Sutama');
    expect(store.phone, '081234567801');
    expect(store.avatarPath, 'farmer-1/avatar.jpg');
    expect(store.bio, 'Sayur segar langsung dari kebun keluarga.');
    expect(store.lat, -8.112);
    expect(store.lng, 115.088);
    expect(store.landmark, 'Kebun sayur di samping balai banjar');
    expect(store.openingHours, 'Setiap hari 07.00–17.00');
    expect(store.products, hasLength(2));

    final available = store.products.first;
    expect(available.name, 'Bayam Hijau');
    expect(available.farmerId, store.id);
    expect(available.farmerName, 'Made Sutama');
    expect(available.farmerAvatarPath, 'farmer-1/avatar.jpg');
    expect(available.farmerLat, -8.112);
    expect(available.farmerLng, 115.088);
    expect(available.unit, ProductUnit.ikat);
    expect(available.stock, 25);

    final outOfStock = store.products.last;
    expect(outOfStock.name, 'Cabai Rawit');
    expect(outOfStock.unit, ProductUnit.pack);
    expect(outOfStock.stock, 0);
  });

  test('fromJson mendukung field opsional null, pickup berupa list, dan produk embedded', () {
    final store = FarmerStore.fromJson(
      sampleProfileJson(
        avatarPath: null,
        bio: null,
        pickupLocations: const [
          {
            'lat': -8,
            'lng': 115,
            'landmark': 'Rumah bercat hijau dekat pasar desa',
            'opening_hours': 'Senin–Sabtu 08.00–16.00',
          },
        ],
        embeddedProducts: [sampleProductRow(unitNote: null, description: null)],
      ),
    );

    expect(store.avatarPath, isNull);
    expect(store.bio, isNull);
    expect(store.lat, -8.0);
    expect(store.lng, 115.0);
    expect(store.products, hasLength(1));
    expect(store.products.single.unitNote, isNull);
    expect(store.products.single.description, isNull);
  });

  test('fromJson melempar StateError bila pickup_locations kosong', () {
    expect(
      () => FarmerStore.fromJson(sampleProfileJson(pickupLocations: null)),
      throwsStateError,
    );
    expect(
      () => FarmerStore.fromJson(
        sampleProfileJson(pickupLocations: const <dynamic>[]),
      ),
      throwsStateError,
    );
  });

  test('CatalogProduct.fromStoreProductJson memetakan field produk toko', () {
    final product = CatalogProduct.fromStoreProductJson(
      {
        'id': 'prod-store-1',
        'name': 'Wortel',
        'description': 'Manis dan renyah.',
        'price': 10000,
        'unit': 'kg',
        'unit_note': null,
        'stock': 0,
        'photo_paths': ['seed/wortel.jpg'],
        'created_at': '2026-12-13T04:00:00Z',
        'categories': {'name': 'Umbi-umbian'},
      },
      farmerId: 'farmer-9',
      farmerName: 'Ketut Ayu',
      farmerAvatarPath: 'farmer-9/avatar.jpg',
      farmerLat: -8.13,
      farmerLng: 115.1,
    );

    expect(product.id, 'prod-store-1');
    expect(product.farmerId, 'farmer-9');
    expect(product.farmerName, 'Ketut Ayu');
    expect(product.farmerAvatarPath, 'farmer-9/avatar.jpg');
    expect(product.farmerLat, -8.13);
    expect(product.farmerLng, 115.1);
    expect(product.price, 10000);
    expect(product.unit, ProductUnit.kg);
    expect(product.stock, 0);
    expect(product.categoryName, 'Umbi-umbian');
    expect(product.description, 'Manis dan renyah.');
  });
}
