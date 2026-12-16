import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';
import 'package:nyayur/features/account/account_routes.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/account/providers/profile_provider.dart';
import 'package:nyayur/features/account/screens/about_screen.dart';
import 'package:nyayur/features/account/screens/account_screen.dart';
import 'package:nyayur/features/account/screens/edit_profile_screen.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/test_app.dart';
import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_profile_repository.dart';

void main() {
  late FakeAuthRepository authRepo;
  late FakeProfileRepository profileRepo;
  late AuthProvider auth;
  late ProfileProvider profiles;

  setUp(() {
    authRepo = FakeAuthRepository(
      currentUserId: buyerProfile.id,
      currentUserEmail: 'b1@contoh.id',
    );
    profileRepo = FakeProfileRepository(buyerProfile);
    auth = AuthProvider(authRepo, profileRepo);
    profiles = ProfileProvider(authRepo, profileRepo);
  });

  Widget withProviders(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: profiles),
    ],
    child: child,
  );

  /// Memasang S03 lalu satu frame lagi agar `load()` dari initState selesai.
  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(withProviders(testApp(const AccountScreen())));
    await tester.pump();
  }

  Future<void> tapMenu(WidgetTester tester, String label) async {
    final item = find.widgetWithText(ListTile, label);
    await tester.ensureVisible(item);
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  testWidgets('memuat: skeleton tampil sampai profil diterima', (tester) async {
    profileRepo.gate = Completer();
    await pumpScreen(tester);
    expect(find.byType(SkeletonDetail), findsOneWidget);

    profileRepo.gate!.complete();
    await tester.pump();
    expect(find.byType(SkeletonDetail), findsNothing);
    expect(find.text('Budi Pembeli'), findsOneWidget);
  });

  testWidgets('gagal koneksi: pesan tampil dan Coba lagi memuat ulang', (
    tester,
  ) async {
    profileRepo.error = const SocketException('Failed host lookup');
    await pumpScreen(tester);
    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);

    profileRepo.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    expect(find.text('Budi Pembeli'), findsOneWidget);
    expect(profileRepo.fetchCount, 2);
  });

  testWidgets('pembeli: inisial, nama, peran, email, nomor HP, tanpa patokan', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('BP'), findsOneWidget);
    expect(find.text('Budi Pembeli'), findsOneWidget);
    expect(find.text('Pembeli'), findsOneWidget);
    expect(find.text('b1@contoh.id'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);
    expect(find.text('Patokan lokasi pengambilan'), findsNothing);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.foregroundImage, isNull);
  });

  testWidgets('petani: foto, peran, dan patokan; tanpa lokasi "Belum diisi"', (
    tester,
  ) async {
    authRepo.currentUserId = farmerWithPhotoProfile.id;
    profileRepo.profile = farmerWithPhotoProfile;
    await pumpScreen(tester);

    expect(find.text('PT'), findsOneWidget);
    expect(find.text('Petani'), findsOneWidget);
    expect(find.text('Patokan lokasi pengambilan'), findsOneWidget);
    expect(find.text('Depan balai desa'), findsOneWidget);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(
      avatar.foregroundImage,
      isA<NetworkImage>().having(
        (image) => image.url,
        'url',
        'https://contoh.test/avatars/farmer-1/avatar.jpg',
      ),
    );

    authRepo.currentUserId = newFarmerProfile.id;
    profileRepo.profile = newFarmerProfile;
    await profiles.load();
    await tester.pump();
    expect(find.text('Belum diisi'), findsOneWidget);
  });

  testWidgets('keluar: Batal tetap di S03, Keluar mengakhiri sesi', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tapMenu(tester, 'Keluar');
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmDialog), findsNothing);
    expect(auth.isSignedIn, isTrue);

    await tapMenu(tester, 'Keluar');
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(auth.isSignedIn, isFalse);
  });

  testWidgets('menu membuka S04 dan Tentang; kembali dari S04 memuat ulang', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: AppRoutes.account,
      routes: [
        GoRoute(
          path: AppRoutes.account,
          builder: (_, _) => const AccountScreen(),
        ),
        ...accountRoutes,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      withProviders(
        MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pump();

    await tapMenu(tester, 'Edit Profil');
    expect(find.byType(EditProfileScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(profileRepo.fetchCount, 2);

    await tapMenu(tester, 'Tentang Aplikasi');
    expect(find.byType(AboutScreen), findsOneWidget);
  });

  testWidgets('tanpa overflow di 360×640 potret dan lanskap', (tester) async {
    authRepo.currentUserId = farmerProfile.id;
    profileRepo.profile = farmerProfile;
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final size in const [Size(360, 640), Size(640, 360)]) {
      tester.view.physicalSize = size;
      await pumpScreen(tester);
      expect(find.text('Pak Tani'), findsOneWidget);
    }
  });
}
