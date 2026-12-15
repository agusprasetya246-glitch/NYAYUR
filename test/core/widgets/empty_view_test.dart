import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/empty_view.dart';

import 'test_app.dart';

void main() {
  testWidgets('menampilkan pesan dan tombol aksi yang dapat diketuk', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      testApp(
        EmptyView(
          message: 'Belum ada produk. Tambahkan produk pertamamu.',
          actionLabel: 'Tambah produk',
          onAction: () => taps++,
        ),
      ),
    );

    expect(
      find.text('Belum ada produk. Tambahkan produk pertamamu.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tambah produk'));
    expect(taps, 1);
  });

  testWidgets('tanpa aksi tidak menampilkan tombol', (tester) async {
    await tester.pumpWidget(
      testApp(const EmptyView(message: 'Petani ini belum punya produk')),
    );

    expect(find.text('Petani ini belum punya produk'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('muat di potret, lanskap, dan saat keyboard terbuka', (
    tester,
  ) async {
    await pumpInEverySize(
      tester,
      EmptyView(
        message: 'Belum ada pesanan aktif',
        actionLabel: 'Mulai belanja',
        onAction: () {},
      ),
    );

    expect(find.text('Mulai belanja'), findsOneWidget);
  });
}
