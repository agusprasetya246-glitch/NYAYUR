import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/config/env.dart';
import 'package:nyayur/core/config/env_error_app.dart';

void main() {
  group('Env', () {
    test('tanpa dart-define, kedua kunci dianggap belum diisi', () {
      expect(Env.isConfigured, isFalse);
      expect(Env.missingKeys(), ['SUPABASE_URL', 'SUPABASE_ANON_KEY']);
    });

    test('missingKeys hanya berisi kunci yang nilainya kosong', () {
      expect(
        Env.missingKeys(url: 'https://contoh.supabase.co', anonKey: ''),
        ['SUPABASE_ANON_KEY'],
      );
      expect(
        Env.missingKeys(url: '', anonKey: 'kunci-contoh'),
        ['SUPABASE_URL'],
      );
      expect(
        Env.missingKeys(
          url: 'https://contoh.supabase.co',
          anonKey: 'kunci-contoh',
        ),
        isEmpty,
      );
    });
  });

  group('EnvErrorApp', () {
    const keys = ['SUPABASE_URL', 'SUPABASE_ANON_KEY'];

    testWidgets('menampilkan pesan, nama kunci, dan perintah menjalankan',
        (tester) async {
      await tester.pumpWidget(const EnvErrorApp(missingKeys: keys));

      expect(find.text('Konfigurasi belum lengkap'), findsOneWidget);
      expect(find.text('• SUPABASE_URL'), findsOneWidget);
      expect(find.text('• SUPABASE_ANON_KEY'), findsOneWidget);
      expect(find.text(EnvErrorApp.runCommand), findsOneWidget);
      expect(
        EnvErrorApp.runCommand,
        r'flutter run --dart-define-from-file=..\nyayur.env',
      );
    });

    for (final size in const [Size(360, 640), Size(640, 360)]) {
      testWidgets('tanpa overflow di layar ${size.width.toInt()}×'
          '${size.height.toInt()} dp', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(const EnvErrorApp(missingKeys: keys));

        expect(tester.takeException(), isNull);
      });
    }
  });
}
