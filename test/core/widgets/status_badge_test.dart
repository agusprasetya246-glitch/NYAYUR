import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/theme/app_colors.dart';
import 'package:nyayur/core/widgets/status_badge.dart';

import 'test_app.dart';

void main() {
  testWidgets('label dan warna setiap status sesuai ARCHITECTURE 3.2', (
    tester,
  ) async {
    const expected = {
      OrderStatus.pending: (AppColors.cornLight, AppColors.cornDark),
      OrderStatus.accepted: (AppColors.eggplantLight, AppColors.eggplantDark),
      OrderStatus.ready: (AppColors.carrotLight, AppColors.carrotDark),
      OrderStatus.completed: (AppColors.greenLight, AppColors.greenDark),
      OrderStatus.rejected: (AppColors.tomatoLight, AppColors.tomatoDark),
      OrderStatus.cancelled: (AppColors.tomatoLight, AppColors.tomatoDark),
    };

    for (final MapEntry(key: status, value: (background, foreground))
        in expected.entries) {
      await tester.pumpWidget(testApp(StatusBadge(status)));

      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(StatusBadge),
          matching: find.byType(DecoratedBox),
        ),
      );
      final text = tester.widget<Text>(find.text(status.label));
      expect((box.decoration as ShapeDecoration).color, background);
      expect(text.style?.color, foreground);
    }
  });
}
