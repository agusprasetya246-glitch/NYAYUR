import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/theme/app_colors.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/account/screens/login_screen.dart';
import 'package:nyayur/main.dart';
import 'package:provider/provider.dart';

import '../features/account/fakes/fake_auth_repository.dart';
import '../features/account/fakes/fake_profile_repository.dart';

void main() {
  testWidgets('NyayurApp membuka Login dengan tema krem dan locale id_ID', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            AuthProvider(FakeAuthRepository(), FakeProfileRepository()),
        child: const NyayurApp(),
      ),
    );

    expect(find.byType(LoginScreen), findsOneWidget);

    final context = tester.element(find.byType(Scaffold));
    expect(Localizations.localeOf(context), const Locale('id', 'ID'));
    expect(MaterialLocalizations.of(context).backButtonTooltip, 'Kembali');
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.sackCream);
  });
}
