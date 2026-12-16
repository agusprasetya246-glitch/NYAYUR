import 'dart:async';

import 'package:nyayur/features/farmer_products/models/farmer_product.dart';
import 'package:nyayur/features/farmer_products/models/product_form_photo.dart';
import 'package:nyayur/features/farmer_products/repositories/farmer_product_repository.dart';
import 'package:nyayur/core/data/product_unit.dart';

class FakeFarmerProductRepository implements FarmerProductRepository {
  FakeFarmerProductRepository([List<FarmerProduct> products = const []])
    : products = List.of(products);

  List<FarmerProduct> products;
  Object? error;
  Completer<void>? gate;
  Object? saveError;
  Completer<void>? saveGate;
  Object? actionError;
  Completer<void>? actionGate;
  FarmerProduct? productToEdit;
  FarmerProduct? detailProduct;
  bool? updatedIsActive;
  final List<String> archivedProductIds = [];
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
  Future<FarmerProduct?> fetchFarmerProduct({
    required String farmerId,
    required String productId,
  }) async {
    await gate?.future;
    if (error case final error?) throw error;
    final matches = products.where((item) => item.id == productId);
    final product = detailProduct?.id == productId
        ? detailProduct
        : matches.isEmpty
        ? null
        : matches.first;
    if (product?.id != productId || product?.farmerId != farmerId) return null;
    return product;
  }

  @override
  Future<void> updateStock({
    required String farmerId,
    required String productId,
    required int stock,
  }) async {
    await _waitForAction();
    savedStock = stock;
    detailProduct = _copyDetail(stock: stock);
  }

  @override
  Future<void> updateActive({
    required String farmerId,
    required String productId,
    required bool isActive,
  }) async {
    await _waitForAction();
    updatedIsActive = isActive;
    detailProduct = _copyDetail(isActive: isActive);
  }

  @override
  Future<void> archive({
    required String farmerId,
    required String productId,
  }) async {
    await _waitForAction();
    archivedProductIds.add(productId);
    products.removeWhere((product) => product.id == productId);
    detailProduct = null;
  }

  Future<void> _waitForAction() async {
    await actionGate?.future;
    if (actionError case final error?) throw error;
  }

  FarmerProduct? _copyDetail({int? stock, bool? isActive}) {
    final product = detailProduct;
    if (product == null) return null;
    return FarmerProduct(
      id: product.id,
      farmerId: product.farmerId,
      categoryId: product.categoryId,
      categoryName: product.categoryName,
      name: product.name,
      description: product.description,
      price: product.price,
      unit: product.unit,
      unitNote: product.unitNote,
      stock: stock ?? product.stock,
      photoPaths: product.photoPaths,
      photoUrls: product.photoUrls,
      isActive: isActive ?? product.isActive,
      createdAt: product.createdAt,
    );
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
