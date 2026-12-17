import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nyayur/core/router/app_router.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/features/account/models/profile.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/account/screens/login_screen.dart';
import 'package:nyayur/features/account/screens/register_screen.dart';
import 'package:nyayur/features/account/screens/splash_screen.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';
import 'package:provider/provider.dart';

import '../../features/account/fakes/fake_auth_repository.dart';
import '../../features/account/fakes/fake_profile_repository.dart';
import '../../features/orders/fakes/fake_cart_repository.dart';

/// Screen tab tiruan berisi path-nya, agar test tidak bergantung pada isi
/// dan provider screen tab milik modul lain.
final _tabStubs = {
  for (final path in const [
    AppRoutes.catalog,
    AppRoutes.farmerMap,
    AppRoutes.cart,
    AppRoutes.orders,
    AppRoutes.account,
    AppRoutes.myProducts,
    AppRoutes.pickupLocation,
  ])
    path: Text(path),
};

/// AuthProvider dengan sesi tersimpan dan [profile] sudah dimuat.
Future<AuthProvider> signedIn(Profile profile) async {
  final auth = AuthProvider(
    FakeAuthRepository(currentUserId: profile.id),
    FakeProfileRepository(profile),
  );
  await auth.refreshProfile();
  return auth;
}

/// Memasang router di layar 360×640 lalu membuka [location], jika ada.
/// Tab Keranjang membaca [CartProvider] palsu yang kosong. RenderFlex overflow
/// membuat test gagal.
Future<GoRouter> pumpRouter(
  WidgetTester tester,
  AuthProvider auth, [
  String? location,
]) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 640);
  final router = AppRouter.create(auth, tabScreens: _tabStubs);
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
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  if (location != null) router.go(location);
  // pump(): indikator memuat Splash berputar terus, pumpAndSettle tidak selesai.
  await tester.pump();
  return router;
}

/// Mengetuk setiap tab di [tabs] (label → path) dan memeriksa screen tab yang
/// terbuka, lalu memutar ke lanskap.
Future<void> expectShell(WidgetTester tester, Map<String, String> tabs) async {
  expect(find.byType(NavigationDestination), findsNWidgets(tabs.length));
  for (final MapEntry(key: label, value: path) in tabs.entries) {
    await tester.tap(find.widgetWithText(NavigationDestination, label));
    await tester.pumpAndSettle();
    expect(find.text(path), findsOneWidget, reason: label);
  }

  tester.view.physicalSize = const Size(640, 360);
  await tester.pump();
}

void main() {
  testWidgets('shell pembeli menampilkan 5 tab', (tester) async {
    await pumpRouter(tester, await signedIn(buyerProfile));
    await expectShell(tester, {
      'Beranda': AppRoutes.catalog,
      'Peta': AppRoutes.farmerMap,
      'Keranjang': AppRoutes.cart,
      'Pesanan': AppRoutes.orders,
      'Akun': AppRoutes.account,
    });
  });

  testWidgets('tab Keranjang menampilkan jumlah item dari CartProvider', (
    tester,
  ) async {
    await pumpRouter(tester, await signedIn(buyerProfile));
    final count = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('3'),
    );
    expect(count, findsNothing);

    final cart = tester.element(find.byType(NavigationBar)).read<CartProvider>();
    await cart.addItem(sampleCartItem(productId: 'p1', quantity: 3));
    await tester.pump();
    expect(count, findsOneWidget);

    await cart.removeItem('p1');
    await tester.pump();
    expect(count, findsNothing);
  });

  testWidgets('shell petani menampilkan 4 tab', (tester) async {
    await pumpRouter(tester, await signedIn(farmerProfile));
    await expectShell(tester, {
      'Produk Saya': AppRoutes.myProducts,
      'Pesanan': AppRoutes.orders,
      'Lokasi': AppRoutes.pickupLocation,
      'Akun': AppRoutes.account,
    });
  });

  group('pengalihan', () {
    testWidgets('belum masuk: semua screen dialihkan ke S01, kecuali S02', (
      tester,
    ) async {
      final auth = AuthProvider(FakeAuthRepository(), FakeProfileRepository());
      final router = await pumpRouter(tester, auth, AppRoutes.orders);
      expect(find.byType(LoginScreen), findsOneWidget);

      router.go(AppRoutes.register);
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
    });

    testWidgets('sesi ada tetapi profil belum dimuat: Splash', (tester) async {
      final auth = AuthProvider(
        FakeAuthRepository(currentUserId: buyerProfile.id),
        FakeProfileRepository(buyerProfile),
      );
      await pumpRouter(tester, auth);
      expect(find.byType(SplashScreen), findsOneWidget);

      await auth.refreshProfile();
      await tester.pumpAndSettle();
      expect(find.text(AppRoutes.catalog), findsOneWidget);
    });

    testWidgets('masuk dari S01 membuka S09; keluar kembali ke S01', (
      tester,
    ) async {
      final auth = AuthProvider(
        FakeAuthRepository(signedInId: buyerProfile.id),
        FakeProfileRepository(buyerProfile),
      );
      await pumpRouter(tester, auth);

      await auth.signIn(email: 'b1@contoh.id', password: 'rahasia123');
      await tester.pumpAndSettle();
      expect(find.text(AppRoutes.catalog), findsOneWidget);

      await auth.signOut();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('petani ke S05, atau S08 jika lokasi belum diisi', (
      tester,
    ) async {
      await pumpRouter(tester, await signedIn(farmerProfile));
      expect(find.text(AppRoutes.myProducts), findsOneWidget);
    });

    testWidgets('petani baru ke S08 tetapi tetap boleh membuka S05', (
      tester,
    ) async {
      final router = await pumpRouter(tester, await signedIn(newFarmerProfile));
      expect(find.text(AppRoutes.pickupLocation), findsOneWidget);

      router.go(AppRoutes.myProducts);
      await tester.pumpAndSettle();
      expect(find.text(AppRoutes.myProducts), findsOneWidget);
    });

    testWidgets('screen milik peran lain dialihkan ke beranda sendiri', (
      tester,
    ) async {
      await pumpRouter(
        tester,
        await signedIn(buyerProfile),
        AppRoutes.myProducts,
      );
      expect(find.text(AppRoutes.catalog), findsOneWidget);

      await pumpRouter(tester, await signedIn(farmerProfile), AppRoutes.cart);
      expect(find.text(AppRoutes.myProducts), findsOneWidget);
    });

    testWidgets('profil tidak ditemukan saat dibuka: kembali ke S01', (
      tester,
    ) async {
      final auth = AuthProvider(
        FakeAuthRepository(currentUserId: 'tanpa-profil'),
        FakeProfileRepository(),
      );
      await pumpRouter(tester, auth);

      await auth.refreshProfile();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(AuthProvider.profileNotFoundMessage), findsOneWidget);
    });
  });
}
