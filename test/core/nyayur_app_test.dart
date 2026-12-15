import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/theme/app_colors.dart';
import 'package:nyayur/features/account/screens/login_screen.dart';
import 'package:nyayur/main.dart';

void main() {
  testWidgets('NyayurApp membuka Login dengan tema krem dan locale id_ID', (
    tester,
  ) async {
    await tester.pumpWidget(const NyayurApp());

    expect(find.byType(LoginScreen), findsOneWidget);

    final context = tester.element(find.byType(Scaffold));
    expect(Localizations.localeOf(context), const Locale('id', 'ID'));
    expect(MaterialLocalizations.of(context).backButtonTooltip, 'Kembali');
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.sackCream);
  });
}
