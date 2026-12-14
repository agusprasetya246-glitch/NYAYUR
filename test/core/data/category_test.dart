import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/category.dart';

void main() {
  test('Category.fromJson membaca id dan name', () {
    final category = Category.fromJson({'id': 1, 'name': 'Sayur Daun'});

    expect(category.id, 1);
    expect(category.name, 'Sayur Daun');
  });
}
