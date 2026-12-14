import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/skeleton_list.dart';

import 'test_app.dart';

void main() {
  testWidgets('kartu berlabel Memuat, muat di potret, lanskap, dan saat '
      'keyboard terbuka', (tester) async {
    await pumpInEverySize(tester, const SkeletonList());

    expect(find.bySemanticsLabel('Memuat'), findsOneWidget);
    expect(find.byType(Card), findsWidgets);
  });
}
