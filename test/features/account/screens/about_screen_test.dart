import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/config/app_info.dart';
import 'package:nyayur/features/account/screens/about_screen.dart';

import '../../../core/widgets/test_app.dart';

void main() {
  testWidgets('nama, versi, deskripsi, serta nama dan NIM tim', (tester) async {
    // Baris tabel tim, misalnya `| 1 | Agus Prasetya | 2415051039 | ...`.
    final team = RegExp(r'^\| \d \| (.+?) \| (\d+) \|', multiLine: true)
        .allMatches(File('docs/input/ide.md').readAsStringSync())
        .map((row) => (row[1]!, row[2]!))
        .toList();
    expect(team, hasLength(4));

    await tester.pumpWidget(testApp(const AboutScreen()));
    expect(find.text(AppInfo.name), findsOneWidget);
    expect(find.text('Versi 1.0.0'), findsOneWidget);
    expect(find.textContaining('petani sayur skala kecil'), findsOneWidget);

    for (final (name, nim) in team) {
      await tester.scrollUntilVisible(find.text('NIM $nim'), 100);
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('tanpa overflow di 360×640 potret dan lanskap', (tester) async {
    await pumpInEverySize(tester, const AboutScreen());
    expect(find.text('Tentang Aplikasi'), findsOneWidget);
  });
}
