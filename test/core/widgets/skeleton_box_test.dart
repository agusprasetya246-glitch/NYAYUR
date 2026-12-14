import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/skeleton_box.dart';

import 'test_app.dart';

void main() {
  double opacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find.descendant(
          of: find.byType(SkeletonBox),
          matching: find.byType(FadeTransition),
        ),
      )
      .opacity
      .value;

  testWidgets('berdenyut pelan antara opacity 0,4 dan 1', (tester) async {
    await tester.pumpWidget(
      testApp(const SkeletonBox(width: 120, height: 16)),
    );

    expect(opacity(tester), closeTo(0.4, 0.01));
    await tester.pump(const Duration(seconds: 1));
    expect(opacity(tester), closeTo(1, 0.01));
    await tester.pump(const Duration(seconds: 1));
    expect(opacity(tester), closeTo(0.4, 0.01));
  });

  testWidgets('diam saat animasi perangkat dimatikan', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(
      testApp(const SkeletonBox(width: 120, height: 16)),
    );

    expect(opacity(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
