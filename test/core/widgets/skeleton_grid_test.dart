import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/skeleton_grid.dart';

import 'test_app.dart';

void main() {
  testWidgets('2 kolom di potret, 3–4 kolom di lanskap', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    for (final (size, columns) in const [
      (Size(360, 640), 2),
      (Size(412, 915), 2),
      (Size(640, 360), 3),
      (Size(915, 412), 4),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(testApp(const SkeletonGrid()));

      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, columns, reason: '$size');
    }
  });

  testWidgets('berlabel Memuat, muat di potret, lanskap, dan saat keyboard '
      'terbuka', (tester) async {
    await pumpInEverySize(tester, const SkeletonGrid());

    expect(find.bySemanticsLabel('Memuat'), findsOneWidget);
  });
}
