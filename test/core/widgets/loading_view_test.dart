import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/loading_view.dart';

import 'test_app.dart';

void main() {
  testWidgets('menampilkan indikator putar berlabel Memuat', (tester) async {
    await tester.pumpWidget(testApp(const LoadingView()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.bySemanticsLabel('Memuat'), findsOneWidget);
  });
}
