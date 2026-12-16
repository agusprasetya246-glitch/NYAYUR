import 'package:nyayur/core/data/product_unit.dart';

/// Produk milik petani untuk S05 (products, ARCHITECTURE 4.3).
class FarmerProduct {
  const FarmerProduct({
    required this.id,
    required this.farmerId,
    required this.categoryId,
    this.categoryName,
    required this.name,
    required this.description,
    required this.price,
    required this.unit,
    required this.unitNote,
    required this.stock,
    required this.photoPaths,
    required this.photoUrls,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String farmerId;
  final int categoryId;
  final String? categoryName;
  final String name;
  final String? description;
  final int price;
  final ProductUnit unit;
  final String? unitNote;
  final int stock;
  final List<String> photoPaths;
  final List<String> photoUrls;
  final bool isActive;
  final DateTime createdAt;

  String? get primaryPhotoUrl => photoUrls.isEmpty ? null : photoUrls.first;

  factory FarmerProduct.fromJson(
    Map<String, dynamic> json, {
    required List<String> photoUrls,
    String? categoryName,
  }) {
    return FarmerProduct(
      id: json['id'] as String,
      farmerId: json['farmer_id'] as String,
      categoryId: json['category_id'] as int,
      categoryName: categoryName,
      name: json['name'] as String,
      description: json['description'] as String?,
      price: json['price'] as int,
      unit: ProductUnit.values.byName(json['unit'] as String),
      unitNote: json['unit_note'] as String?,
      stock: json['stock'] as int,
      photoPaths: List<String>.unmodifiable(
        (json['photo_paths'] as List<dynamic>).cast<String>(),
      ),
      photoUrls: List<String>.unmodifiable(photoUrls),
      isActive: json['is_active'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
