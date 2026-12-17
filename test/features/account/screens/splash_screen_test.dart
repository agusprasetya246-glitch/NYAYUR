import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/config/app_info.dart';
import 'package:nyayur/core/router/app_router.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/account/screens/splash_screen.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';
import 'package:provider/provider.dart';

import '../../orders/fakes/fake_cart_repository.dart';
import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_profile_repository.dart';

const _offline = SocketException('Failed host lookup');

void main() {
  late FakeProfileRepository profileRepo;

  setUp(() => profileRepo = FakeProfileRepository(buyerProfile));

  /// Membuka aplikasi di layar 360×640 dengan sesi tersimpan; profil mulai
  /// dimuat seperti di `accountProviders`. Screen tab beranda diganti teks
  /// path-nya agar tidak bergantung pada provider modul lain; tab Keranjang
  /// di shell pembeli membaca [CartProvider] palsu yang kosong.
  Future<void> openApp(WidgetTester tester) async {
    final auth = AuthProvider(
      FakeAuthRepository(currentUserId: 'user-1'),
      profileRepo,
    )..refreshProfile();
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    final router = AppRouter.create(
      auth,
      tabScreens: {
        AppRoutes.catalog: const Text(AppRoutes.catalog),
        AppRoutes.myProducts: const Text(AppRoutes.myProducts),
      },
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(
            create: (_) =>
                CartProvider(FakeCartRepository(), FakeLocationService()),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    // pump(): indikator memuat berputar terus, pumpAndSettle tidak selesai.
    await tester.pump();
  }

  for (final (profile, home) in const [
    (buyerProfile, AppRoutes.catalog),
    (farmerProfile, AppRoutes.myProducts),
  ]) {
    testWidgets('offline: pesan dan Coba lagi; setelah online ke $home', (
      tester,
    ) async {
      profileRepo
        ..profile = profile
        ..error = _offline;
      await openApp(tester);
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
      expect(profileRepo.fetchCount, 2);

      profileRepo
        ..error = null
        ..gate = Completer();
      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      expect(find.text('Coba lagi'), findsNothing);
      expect(find.text(AppInfo.name), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      profileRepo.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text(home), findsOneWidget);
    });
  }

  testWidgets('memuat dan gagal tanpa overflow di potret dan lanskap', (
    tester,
  ) async {
    Future<void> expectInBothOrientations(Finder finder) async {
      for (final size in const [Size(360, 640), Size(640, 360)]) {
        tester.view.physicalSize = size;
        await tester.pump();
        expect(finder, findsOneWidget);
      }
    }

    profileRepo.gate = Completer();
    await openApp(tester);
    await expectInBothOrientations(find.byType(CircularProgressIndicator));

    profileRepo
      ..error = _offline
      ..gate!.complete();
    await expectInBothOrientations(find.text('Coba lagi'));
  });
}
