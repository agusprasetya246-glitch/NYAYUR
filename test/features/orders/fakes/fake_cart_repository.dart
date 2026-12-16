import 'dart:async';

import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/features/orders/models/cart_item.dart';
import 'package:nyayur/features/orders/repositories/cart_repository.dart';

CartItem sampleCartItem({
  String productId = 'p1',
  int quantity = 2,
  String name = 'Bayam Hijau',
  String? photoUrl,
  int price = 3000,
  ProductUnit unit = ProductUnit.ikat,
  int stock = 5,
  String farmerId = 'f1',
  String farmerName = 'Pak Made',
  double? farmerLat = -8.112,
  double? farmerLng = 115.088,
  DateTime? updatedAt,
  bool priceUpdated = false,
  String? stockNotice,
  bool available = true,
}) => CartItem(
  productId: productId,
  quantity: quantity,
  name: name,
  photoUrl: photoUrl,
  price: price,
  unit: unit,
  stock: stock,
  farmerId: farmerId,
  farmerName: farmerName,
  farmerLat: farmerLat,
  farmerLng: farmerLng,
  updatedAt: updatedAt ?? DateTime(2026, 12, 12, 8, 15),
  priceUpdated: priceUpdated,
  stockNotice: stockNotice,
  available: available,
);

class FakeCartRepository implements CartRepository {
  FakeCartRepository({
    Map<String, List<CartItem>>? initialStorage,
    Map<String, CartProductSnapshot>? latestProducts,
  }) : storage = initialStorage ?? {},
       latestProducts = latestProducts ?? {};

  final Map<String, List<CartItem>> storage;
  Map<String, CartProductSnapshot> latestProducts;
  final List<String> clearedUsers = [];
  Object? fetchError;
  Completer<void>? fetchGate;

  @override
  Future<List<CartItem>> load(String userId) async =>
      List.of(storage[userId] ?? const []);

  @override
  Future<void> save(String userId, List<CartItem> items) async {
    storage[userId] = List.of(items);
  }

  @override
  Future<void> clear(String userId) async {
    clearedUsers.add(userId);
    storage.remove(userId);
  }

  @override
  Future<Map<String, CartProductSnapshot>> fetchLatestProducts(
    List<String> productIds,
  ) async {
    if (fetchGate != null) {
      await fetchGate!.future;
    }
    if (fetchError != null) throw fetchError!;
    return {
      for (final id in productIds)
        if (latestProducts.containsKey(id)) id: latestProducts[id]!,
    };
  }
}

class FakeLocationService implements LocationService {
  FakeLocationService({this.position});

  LatLng? position;

  @override
  Future<LocationStatus> requestAccess() async =>
      position == null ? LocationStatus.denied : LocationStatus.granted;

  @override
  Future<LatLng?> currentPosition() async => position;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppSettings() async => true;
}
