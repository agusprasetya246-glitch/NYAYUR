import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/orders/models/cart_item.dart';

import '../fakes/fake_cart_repository.dart';

void main() {
  test('toJson dan fromJson mempertahankan semua field KR-01 dan status KR-05', () {
    final original = sampleCartItem(
      photoUrl: 'https://contoh.id/bayam.jpg',
      priceUpdated: true,
      stockNotice: 'Stok tinggal 3',
      available: true,
    );

    final decoded = CartItem.fromJson(original.toJson());

    expect(decoded.productId, original.productId);
    expect(decoded.quantity, original.quantity);
    expect(decoded.name, original.name);
    expect(decoded.photoUrl, original.photoUrl);
    expect(decoded.price, original.price);
    expect(decoded.unit, ProductUnit.ikat);
    expect(decoded.stock, original.stock);
    expect(decoded.farmerId, original.farmerId);
    expect(decoded.farmerName, original.farmerName);
    expect(decoded.farmerLat, original.farmerLat);
    expect(decoded.farmerLng, original.farmerLng);
    expect(decoded.updatedAt, original.updatedAt);
    expect(decoded.priceUpdated, isTrue);
    expect(decoded.stockNotice, 'Stok tinggal 3');
    expect(decoded.available, isTrue);
  });

  test('getter subtotal dan status ketersediaan bekerja sesuai aturan', () {
    final normal = sampleCartItem(price: 4000, quantity: 3, stock: 5);
    expect(normal.subtotal, 12000);
    expect(normal.canCheckout, isTrue);
    expect(normal.isOutOfStock, isFalse);
    expect(normal.isUnavailable, isFalse);

    final outOfStock = sampleCartItem(stock: 0);
    expect(outOfStock.isOutOfStock, isTrue);
    expect(outOfStock.canCheckout, isFalse);

    final unavailable = sampleCartItem(available: false, stock: 5);
    expect(unavailable.isUnavailable, isTrue);
    expect(unavailable.isOutOfStock, isFalse);
    expect(unavailable.canCheckout, isFalse);
  });
}
