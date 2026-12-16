import 'dart:async';

import 'package:nyayur/features/farmer_products/models/farmer_product.dart';
import 'package:nyayur/features/farmer_products/models/product_form_photo.dart';
import 'package:nyayur/features/farmer_products/repositories/farmer_product_repository.dart';
import 'package:nyayur/core/data/product_unit.dart';

class FakeFarmerProductRepository implements FarmerProductRepository {
  FakeFarmerProductRepository([this.products = const []]);

  List<FarmerProduct> products;
  Object? error;
  Completer<void>? gate;
  Object? saveError;
  Completer<void>? saveGate;
  FarmerProduct? productToEdit;
  String? savedProductId;
  String? savedName;
  String? savedDescription;
  int? savedPrice;
  int? savedCategoryId;
  int? savedStock;
  String? savedUnitNote;
  ProductUnit? savedUnit;
  bool? savedIsNew;
  bool? savedIsActive;
  List<ProductFormPhoto>? savedPhotos;
  List<String>? removedPhotoPaths;
  final List<int> requestedOffsets = [];

  @override
  Future<List<FarmerProduct>> fetchPage({
    required String farmerId,
    required int offset,
  }) async {
    requestedOffsets.add(offset);
    await gate?.future;
    if (error case final error?) throw error;
    return products
        .skip(offset)
        .take(FarmerProductRepository.pageSize)
        .toList();
  }

  @override
  Future<FarmerProduct> fetchById(String productId) async {
    if (error case final error?) throw error;
    final product = productToEdit;
    if (product == null || product.id != productId) {
      throw StateError('Produk tidak ditemukan');
    }
    return product;
  }

  @override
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
    await saveGate?.future;
    if (saveError case final error?) throw error;
    savedProductId = productId;
    savedName = name;
    savedDescription = description;
    savedPrice = price;
    savedCategoryId = categoryId;
    savedStock = stock;
    savedUnitNote = unitNote;
    savedUnit = unit;
    savedIsNew = isNew;
    savedIsActive = isActive;
    savedPhotos = photos;
    this.removedPhotoPaths = removedPhotoPaths;
  }
}
