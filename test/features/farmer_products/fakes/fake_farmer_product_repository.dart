import 'dart:async';

import 'package:nyayur/features/farmer_products/models/farmer_product.dart';
import 'package:nyayur/features/farmer_products/repositories/farmer_product_repository.dart';

class FakeFarmerProductRepository implements FarmerProductRepository {
  FakeFarmerProductRepository([this.products = const []]);

  List<FarmerProduct> products;
  Object? error;
  Completer<void>? gate;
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
}
