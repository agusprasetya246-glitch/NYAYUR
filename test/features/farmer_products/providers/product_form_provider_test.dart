import 'dart:typed_data';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/category.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/farmer_products/models/farmer_product.dart';
import 'package:nyayur/features/farmer_products/providers/product_form_provider.dart';

import '../fakes/fake_category_repository.dart';
import '../fakes/fake_farmer_product_repository.dart';

void main() {
  late FakeCategoryRepository categories;
  late FakeFarmerProductRepository products;
  late ProductFormProvider provider;

  setUp(() {
    categories = FakeCategoryRepository([
      const Category(id: 1, name: 'Sayur Daun'),
    ]);
    products = FakeFarmerProductRepository();
    provider = ProductFormProvider(categories, products);
  });

  test('produk baru memakai status aktif dan menyimpan urutan foto', () async {
    await provider.load(farmerId: 'farmer-1');
    expect(provider.categories, hasLength(1));
    expect(provider.isActive, isTrue);

    final first = Uint8List.fromList([1]);
    final second = Uint8List.fromList([2]);
    provider.addPhoto(first);
    provider.addPhoto(second);
    provider.removePhoto(0);
    provider.setActive(false);

    final saved = await provider.save(
      categoryId: 1,
      name: '  Bayam  ',
      description: '  ',
      price: 500,
      unit: ProductUnit.ikat,
      unitNote: '  ',
      stock: 0,
    );

    expect(saved, isTrue);
    expect(products.savedProductId, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(products.savedIsNew, isTrue);
    expect(products.savedName, 'Bayam');
    expect(products.savedDescription, isNull);
    expect(products.savedUnitNote, isNull);
    expect(products.savedIsActive, isFalse);
    expect(products.savedPhotos!.single.bytes, same(second));
    expect(products.removedPhotoPaths, isEmpty);
  });

  test(
    'edit mempertahankan urutan foto dan mencatat foto yang dibuang',
    () async {
      products.productToEdit = _product();
      await provider.load(farmerId: 'farmer-1', productId: 'product-1');

      expect(provider.isActive, isFalse);
      provider.removePhoto(0);
      final added = Uint8List.fromList([3]);
      provider.addPhoto(added);
      provider.setActive(true);

      final saved = await provider.save(
        categoryId: 1,
        name: 'Bayam',
        description: null,
        price: 500,
        unit: ProductUnit.kg,
        unitNote: null,
        stock: 4,
      );

      expect(saved, isTrue);
      expect(products.savedProductId, 'product-1');
      expect(products.savedIsNew, isFalse);
      expect(products.savedIsActive, isTrue);
      expect(products.savedPhotos!.map((photo) => photo.path ?? photo.bytes), [
        'farmer-1/product-1/2.jpg',
        added,
      ]);
      expect(products.removedPhotoPaths, ['farmer-1/product-1/1.jpg']);
    },
  );

  test('kegagalan simpan mempertahankan foto dan menampilkan error', () async {
    await provider.load(farmerId: 'farmer-1');
    final photo = Uint8List.fromList([1]);
    provider.addPhoto(photo);
    products.saveError = const SocketException('offline');

    final saved = await provider.save(
      categoryId: 1,
      name: 'Bayam',
      description: null,
      price: 500,
      unit: ProductUnit.kg,
      unitNote: null,
      stock: 4,
    );

    expect(saved, isFalse);
    expect(provider.saveError, isA<SocketException>());
    expect(provider.photos.single.bytes, same(photo));
  });
}

FarmerProduct _product() => FarmerProduct(
  id: 'product-1',
  farmerId: 'farmer-1',
  categoryId: 1,
  name: 'Bayam',
  description: null,
  price: 500,
  unit: ProductUnit.kg,
  unitNote: null,
  stock: 4,
  photoPaths: const ['farmer-1/product-1/1.jpg', 'farmer-1/product-1/2.jpg'],
  photoUrls: const ['https://contoh.test/1.jpg', 'https://contoh.test/2.jpg'],
  isActive: false,
  createdAt: DateTime.utc(2026),
);
