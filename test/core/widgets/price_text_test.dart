import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/widgets/price_text.dart';

import 'test_app.dart';

void main() {
  testWidgets('harga tanpa satuan', (tester) async {
    await tester.pumpWidget(testApp(const PriceText(12000)));

    expect(find.text('Rp12.000'), findsOneWidget);
  });

  testWidgets('harga per satuan', (tester) async {
    await tester.pumpWidget(
      testApp(const PriceText(12000, unit: ProductUnit.kg)),
    );

    expect(find.text('Rp12.000/kg'), findsOneWidget);
  });

  testWidgets('harga panjang di lebar 100 dp mengecil tanpa terpotong', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 100,
            child: PriceText(10000000, unit: ProductUnit.pack),
          ),
        ),
      ),
    );

    // Teks utuh lebih lebar dari 100 dp, lalu diperkecil agar muat.
    expect(tester.getSize(find.byType(RichText)).width, greaterThan(100));
    expect(tester.getSize(find.byType(PriceText)).width, lessThanOrEqualTo(100));
  });
}
