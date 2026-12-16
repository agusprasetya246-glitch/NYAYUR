import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/orders/models/order.dart';
import 'package:nyayur/features/orders/models/order_item.dart';
import 'package:nyayur/features/orders/models/price_change.dart';

void main() {
  test('OrderItem fromJson dan toJson', () {
    final json = {
      'id': 'oi-1',
      'order_id': 'o-1',
      'product_id': 'p-1',
      'product_name': 'Bayam Hijau',
      'unit': 'ikat',
      'price': 3000,
      'quantity': 2,
      'subtotal': 6000,
    };

    final item = OrderItem.fromJson(json);
    expect(item.unit, ProductUnit.ikat);
    expect(item.subtotal, 6000);
    expect(item.toJson(), json);
  });

  test('Order fromJson dan toJson beserta items', () {
    final json = {
      'id': 'o-1',
      'code': 'NYR-7K3Q2M',
      'buyer_id': 'b-1',
      'farmer_id': 'f-1',
      'status': 'cancelled',
      'note': 'Saya ambil sore',
      'total': 6000,
      'reason': 'Salah pesan',
      'cancelled_by': 'buyer',
      'created_at': '2026-12-15T08:00:00.000Z',
      'accepted_at': null,
      'ready_at': null,
      'completed_at': null,
      'cancelled_at': '2026-12-15T08:10:00.000Z',
      'order_items': [
        {
          'id': 'oi-1',
          'order_id': 'o-1',
          'product_id': 'p-1',
          'product_name': 'Bayam Hijau',
          'unit': 'ikat',
          'price': 3000,
          'quantity': 2,
          'subtotal': 6000,
        },
      ],
    };

    final order = Order.fromJson(json);
    expect(order.code, 'NYR-7K3Q2M');
    expect(order.status, OrderStatus.cancelled);
    expect(order.cancelledBy, UserRole.buyer);
    expect(order.items.length, 1);
    expect(order.toJson(), json);
  });

  test('PriceChange fromJson menangani produk hilang (field null)', () {
    final change = PriceChange.fromJson({
      'product_id': 'p-missing',
      'name': null,
      'price': null,
      'stock': null,
      'available': false,
    });

    expect(change.productId, 'p-missing');
    expect(change.name, isNull);
    expect(change.price, isNull);
    expect(change.stock, isNull);
    expect(change.available, isFalse);
  });
}
