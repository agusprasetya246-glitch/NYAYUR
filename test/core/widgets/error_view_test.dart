import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'test_app.dart';

void main() {
  Future<void> pumpError(WidgetTester tester, Object error) =>
      tester.pumpWidget(testApp(ErrorView(error: error, onRetry: () {})));

  testWidgets('gagal jaringan menampilkan "Tidak ada koneksi internet"', (
    tester,
  ) async {
    for (final error in [
      const SocketException('Failed host lookup'),
      AuthRetryableFetchException(),
    ]) {
      await pumpError(tester, error);
      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
    }
  });

  testWidgets('error lain menampilkan "Gagal memuat data"', (tester) async {
    for (final error in [
      AuthRetryableFetchException(statusCode: '503'),
      Exception('respons tidak terduga'),
    ]) {
      await pumpError(tester, error);
      expect(find.text('Gagal memuat data'), findsOneWidget);
    }
  });

  testWidgets('Coba lagi memanggil onRetry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      testApp(ErrorView(error: Exception(), onRetry: () => retries++)),
    );

    await tester.tap(find.text('Coba lagi'));
    expect(retries, 1);
  });
}
