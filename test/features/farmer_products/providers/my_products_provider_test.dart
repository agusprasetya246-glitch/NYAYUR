import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/farmer_products/models/farmer_product.dart';
import 'package:nyayur/features/farmer_products/providers/my_products_provider.dart';

import '../fakes/fake_farmer_product_repository.dart';

void main() {
  test(
    'memuat 20 produk per halaman dan menambah halaman berikutnya',
    () async {
      final repository = FakeFarmerProductRepository(
        List.generate(21, (index) => product('produk-$index')),
      );
      final provider = MyProductsProvider(repository);

      await provider.load('farmer-1');
      expect(provider.products, hasLength(20));
      expect(provider.hasMore, isTrue);

      await provider.loadMore();
      expect(provider.products, hasLength(21));
      expect(provider.hasMore, isFalse);
      expect(repository.requestedOffsets, [0, 20]);
    },
  );

  test(
    'filter status memperbolehkan Habis beririsan dengan Nonaktif',
    () async {
      final provider = MyProductsProvider(
        FakeFarmerProductRepository([
          product('aktif', isActive: true),
          product('nonaktif', isActive: false),
          product('habis', stock: 0),
          product('nonaktif-habis', isActive: false, stock: 0),
        ]),
      );
      await provider.load('farmer-1');

      provider.setFilter(MyProductsFilter.inactive);
      expect(provider.filteredProducts.map((item) => item.id), [
        'nonaktif',
        'nonaktif-habis',
      ]);

      provider.setFilter(MyProductsFilter.outOfStock);
      expect(provider.filteredProducts.map((item) => item.id), [
        'habis',
        'nonaktif-habis',
      ]);
    },
  );
}

FarmerProduct product(String id, {int stock = 4, bool isActive = true}) {
  return FarmerProduct(
    id: id,
    farmerId: 'farmer-1',
    categoryId: 1,
    name: id,
    description: null,
    price: 2000,
    unit: ProductUnit.ikat,
    unitNote: null,
    stock: stock,
    photoPaths: const [],
    photoUrls: const [],
    isActive: isActive,
    createdAt: DateTime.utc(2026),
  );
}
