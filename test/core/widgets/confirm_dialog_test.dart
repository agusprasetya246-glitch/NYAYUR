import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';

import 'test_app.dart';

void main() {
  bool? result;

  Future<void> openDialog(WidgetTester tester) async {
    result = null;
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await ConfirmDialog.show(
              context,
              title: 'Keluar dari akun?',
              message: 'Kamu perlu masuk lagi untuk memakai Nyayur.',
              confirmLabel: 'Keluar',
            ),
            child: const Text('Buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan judul dan pesan; tombol konfirmasi menghasilkan '
      'true', (tester) async {
    await openDialog(tester);

    expect(find.text('Keluar dari akun?'), findsOneWidget);
    expect(
      find.text('Kamu perlu masuk lagi untuk memakai Nyayur.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Batal menghasilkan false', (tester) async {
    await openDialog(tester);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('mengetuk di luar dialog menghasilkan false', (tester) async {
    await openDialog(tester);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
