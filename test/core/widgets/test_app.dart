import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/theme/app_theme.dart';

Widget testApp(Widget child) =>
    MaterialApp(theme: AppTheme.light, home: Scaffold(body: child));

/// Memasang [child] di layar 360×640 dp dalam potret, lanskap, dan lanskap
/// dengan keyboard terbuka. RenderFlex overflow membuat test gagal.
Future<void> pumpInEverySize(WidgetTester tester, Widget child) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  for (final (size, keyboard) in const [
    (Size(360, 640), 0.0),
    (Size(640, 360), 0.0),
    (Size(640, 360), 200.0),
  ]) {
    tester.view.physicalSize = size;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    await tester.pumpWidget(testApp(child));
  }
}
