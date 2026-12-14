import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/data/user_role.dart';

void main() {
  test('UserRole: nilai database dan label', () {
    expect(UserRole.values.map((role) => role.name), ['farmer', 'buyer']);
    expect(UserRole.values.byName('farmer').label, 'Petani');
    expect(UserRole.values.byName('buyer').label, 'Pembeli');
  });

  test('ProductUnit: nilai database dan label sama', () {
    expect(ProductUnit.values.map((unit) => unit.name), [
      'kg',
      'ikat',
      'buah',
      'pack',
    ]);
    expect(ProductUnit.values.byName('ikat').label, 'ikat');
  });

  test('OrderStatus: nilai database ke label (PS-04)', () {
    final labels = {
      for (final status in OrderStatus.values) status.name: status.label,
    };

    expect(labels, {
      'pending': 'Menunggu',
      'accepted': 'Diterima',
      'ready': 'Siap diambil',
      'completed': 'Selesai',
      'rejected': 'Ditolak',
      'cancelled': 'Dibatalkan',
    });
    expect(OrderStatus.values.byName('ready'), OrderStatus.ready);
  });
}
