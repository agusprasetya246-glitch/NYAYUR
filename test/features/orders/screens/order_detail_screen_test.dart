import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';
import 'package:nyayur/features/account/models/profile.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/orders/providers/order_detail_provider.dart';
import 'package:nyayur/features/orders/screens/order_detail_screen.dart';
import 'package:provider/provider.dart';

import '../../account/fakes/fake_auth_repository.dart';
import '../../account/fakes/fake_profile_repository.dart';
import '../fakes/fake_cart_repository.dart';
import '../fakes/fake_order_repository.dart';

Future<(AuthProvider, FakeOrderRepository, OrderDetailProvider)> _setup(
  Profile profile, {
  FakeOrderRepository? repo,
}) async {
  final auth = AuthProvider(
    FakeAuthRepository(currentUserId: profile.id),
    FakeProfileRepository(profile),
  );
  await auth.refreshProfile();
  final orderRepo = repo ?? FakeOrderRepository();
  final provider = OrderDetailProvider(orderRepo, FakeLocationService());
  return (auth, orderRepo, provider);
}

Widget _wrap(AuthProvider auth, OrderDetailProvider provider) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>.value(value: auth),
    ChangeNotifierProvider<OrderDetailProvider>.value(value: provider),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    home: const OrderDetailScreen(orderId: 'o1'),
  ),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan SkeletonDetail saat memuat awal', (tester) async {
    final repo = FakeOrderRepository()..fetchDetailGate = Completer<void>();
    final (auth, _, provider) = await _setup(buyerProfile, repo: repo);

    await tester.pumpWidget(_wrap(auth, provider));
    await tester.pump();

    expect(find.byType(SkeletonDetail), findsOneWidget);

    repo.fetchDetailGate!.complete();
    await tester.pump();
  });

  testWidgets('menampilkan detail lengkap dan batas ambil saat Siap diambil (PS-07, PS-09, PS-11)', (tester) async {
    final repo = FakeOrderRepository(
      orderDetail: sampleOrderDetail(
        status: OrderStatus.ready,
        readyAt: DateTime(2026, 12, 15, 9, 0),
        note: 'Saya ambil sore',
      ),
    );
    final (auth, _, provider) = await _setup(buyerProfile, repo: repo);

    await tester.pumpWidget(_wrap(auth, provider));
    await tester.pump();
    await tester.pump();

    expect(find.text('NYR-7K3Q2M'), findsOneWidget);
    expect(find.text('Siap diambil'), findsNWidgets(2)); // badge + timeline
    expect(find.textContaining('Ambil paling lambat '), findsOneWidget);
    expect(find.text('Hubungi via WhatsApp'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Bayar tunai Rp15.000 saat mengambil'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Bayar tunai Rp15.000 saat mengambil'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Saya ambil sore'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Saya ambil sore'), findsOneWidget);
  });

  testWidgets('validasi dialog alasan Tolak termasuk opsi Lainnya (PS-05)', (tester) async {
    final repo = FakeOrderRepository(
      orderDetail: sampleOrderDetail(status: OrderStatus.pending),
    );
    final (auth, _, provider) = await _setup(farmerProfile, repo: repo);

    await tester.pumpWidget(_wrap(auth, provider));
    await tester.pump();
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('Tolak'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Tolak'));
    await tester.pump();
    await tester.tap(find.text('Tolak'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Tombol Lanjutkan nonaktif sebelum alasan dipilih.
    final nextButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Lanjutkan'),
    );
    expect(nextButton.onPressed, isNull);

    // Pilih "Lainnya" lalu isi 4 karakter -> error di bawah field.
    await tester.tap(find.text('Lainnya'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), 'abcd');
    await tester.pump();
    expect(find.text('Alasan 5–200 karakter'), findsOneWidget);

    // Perbaiki menjadi 5 karakter -> Lanjutkan -> ConfirmDialog muncul.
    await tester.enterText(find.byType(TextFormField), 'Stok sedang rusak');
    await tester.pump();
    await tester.tap(find.text('Lanjutkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tolak pesanan?'), findsOneWidget);
    expect(find.text('Alasan: Stok sedang rusak'), findsOneWidget);
  });

  testWidgets('gagal koneksi menampilkan ErrorView dengan tombol Coba lagi', (tester) async {
    final repo = FakeOrderRepository()
      ..fetchDetailError = const SocketException('offline');
    final (auth, _, provider) = await _setup(buyerProfile, repo: repo);

    await tester.pumpWidget(_wrap(auth, provider));
    await tester.pump();
    await tester.pump();

    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('tidak overflow di 360x640 potret dan lanskap', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    final repo = FakeOrderRepository(
      orderDetail: sampleOrderDetail(status: OrderStatus.pending),
    );
    final (auth, _, provider) = await _setup(farmerProfile, repo: repo);

    for (final size in const [Size(360, 640), Size(640, 360)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(_wrap(auth, provider));
      await tester.pump();
      await tester.pump();
    }
  });
}
