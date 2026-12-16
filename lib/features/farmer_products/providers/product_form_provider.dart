import 'package:flutter/foundation.dart' hide Category;
import 'package:uuid/uuid.dart';

import 'package:nyayur/core/data/category.dart';
import 'package:nyayur/core/data/category_repository.dart';
import 'package:nyayur/core/data/product_unit.dart';

import '../models/farmer_product.dart';
import '../models/product_form_photo.dart';
import '../repositories/farmer_product_repository.dart';

class ProductFormProvider extends ChangeNotifier {
  ProductFormProvider(this._categoryRepository, this._productRepository);

  final CategoryRepository _categoryRepository;
  final FarmerProductRepository _productRepository;

  List<Category> _categories = const [];
  final List<ProductFormPhoto> _photos = [];
  List<String> _originalPhotoPaths = const [];
  FarmerProduct? _product;
  String? _farmerId;
  Object? _loadError;
  Object? _saveError;
  bool _loading = true;
  bool _saving = false;
  bool _isActive = true;

  List<Category> get categories => _categories;
  List<ProductFormPhoto> get photos => List.unmodifiable(_photos);
  FarmerProduct? get product => _product;
  Object? get loadError => _loadError;
  Object? get saveError => _saveError;
  bool get loading => _loading;
  bool get saving => _saving;
  bool get isActive => _isActive;

  Future<void> load({required String farmerId, String? productId}) async {
    _farmerId = farmerId;
    _loading = true;
    _loadError = null;
    _categories = const [];
    _product = null;
    _photos.clear();
    _originalPhotoPaths = const [];
    _isActive = true;
    notifyListeners();

    try {
      _categories = await _categoryRepository.fetchAll();
      if (productId != null) {
        _product = await _productRepository.fetchById(productId);
        _isActive = _product!.isActive;
        _originalPhotoPaths = _product!.photoPaths;
        for (var index = 0; index < _product!.photoPaths.length; index++) {
          _photos.add(
            ProductFormPhoto.existing(
              path: _product!.photoPaths[index],
              url: _product!.photoUrls[index],
            ),
          );
        }
      }
    } catch (error) {
      _loadError = error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void addPhoto(Uint8List bytes) {
    if (_photos.length >= 3) return;
    _photos.add(ProductFormPhoto.picked(bytes));
    _saveError = null;
    notifyListeners();
  }

  void removePhoto(int index) {
    _photos.removeAt(index);
    _saveError = null;
    notifyListeners();
  }

  void setActive(bool value) {
    if (_isActive == value) return;
    _isActive = value;
    notifyListeners();
  }

  bool get photosChanged =>
      _photos.length != _originalPhotoPaths.length ||
      _photos.asMap().entries.any(
        (entry) =>
            entry.value.path !=
            (entry.key < _originalPhotoPaths.length
                ? _originalPhotoPaths[entry.key]
                : null),
      );

  Future<bool> save({
    required int categoryId,
    required String name,
    required String? description,
    required int price,
    required ProductUnit unit,
    required String? unitNote,
    required int stock,
  }) async {
    if (_saving || _farmerId == null) return false;
    _saving = true;
    _saveError = null;
    notifyListeners();

    try {
      final productId = _product?.id ?? const Uuid().v4();
      final currentPaths = _photos
          .map((photo) => photo.path)
          .whereType<String>()
          .toSet();
      await _productRepository.save(
        farmerId: _farmerId!,
        productId: productId,
        isNew: _product == null,
        categoryId: categoryId,
        name: name.trim(),
        description: _nullableText(description),
        price: price,
        unit: unit,
        unitNote: _nullableText(unitNote),
        stock: stock,
        isActive: _isActive,
        photos: List.unmodifiable(_photos),
        removedPhotoPaths: _originalPhotoPaths
            .where((path) => !currentPaths.contains(path))
            .toList(),
      );
      return true;
    } catch (error) {
      _saveError = error;
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  String? _nullableText(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
