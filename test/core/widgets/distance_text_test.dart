import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/distance_text.dart';

import 'test_app.dart';

void main() {
  testWidgets('menampilkan jarak format LK-05', (tester) async {
    await tester.pumpWidget(testApp(const DistanceText(3.24)));

    expect(find.textContaining('3,2 km'), findsOneWidget);
  });

  testWidgets('tidak tampil jika jarak tidak ada', (tester) async {
    await tester.pumpWidget(testApp(const DistanceText(null)));

    expect(find.byType(Text), findsNothing);
  });
}
