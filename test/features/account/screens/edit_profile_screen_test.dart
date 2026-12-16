import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';
import 'package:nyayur/features/account/account_routes.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/account/providers/profile_provider.dart';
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
      currentUserId: farmerProfile.id,
      currentUserEmail: 'p1@contoh.id',
    );
    profileRepo = FakeProfileRepository(farmerProfile);
    auth = AuthProvider(authRepo, profileRepo);
    profiles = ProfileProvider(authRepo, profileRepo);
  });

  const bioLabel = 'Deskripsi toko (opsional)';
  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Widget withProviders(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: profiles),
    ],
    child: child,
  );

  /// Membuka S04 lewat menu S03, di layar tinggi agar seluruh form terlihat.
  Future<void> openFromAccount(WidgetTester tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1200);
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
    await tester.tap(find.widgetWithText(ListTile, 'Edit Profil'));
    await tester.pumpAndSettle();
  }

  testWidgets('petani: isian terisi, email dan peran tidak dapat diubah, '
      'foto dan deskripsi toko tampil', (tester) async {
    await openFromAccount(tester);

    expect(find.text('p1@contoh.id'), findsOneWidget);
    expect(tester.widget<TextFormField>(field('Email')).enabled, isFalse);
    expect(find.text('Petani'), findsOneWidget);
    expect(tester.widget<TextFormField>(field('Peran')).enabled, isFalse);
    expect(find.text('Pak Tani'), findsOneWidget);
    expect(find.text('081298765432'), findsOneWidget);
    expect(find.text('Kamera'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(field(bioLabel), findsOneWidget);
  });

  testWidgets('pembeli: foto dan deskripsi toko tidak tampil', (tester) async {
    authRepo.currentUserId = buyerProfile.id;
    profileRepo.profile = buyerProfile;
    await openFromAccount(tester);

    expect(find.text('Budi Pembeli'), findsOneWidget);
    expect(find.text('Kamera'), findsNothing);
    expect(find.text('Galeri'), findsNothing);
    expect(field(bioLabel), findsNothing);
  });

  testWidgets('validasi: pesan di bawah field dan tidak menyimpan', (
    tester,
  ) async {
    await openFromAccount(tester);

    await tester.enterText(field('Nama'), 'Ab');
    await tester.enterText(field('Nomor HP'), '0812345');
    await tester.enterText(field(bioLabel), 'a' * 301);
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    for (final (label, message) in const [
      ('Nama', 'Nama 3–50 karakter'),
      ('Nomor HP', 'Nomor HP diawali 08, 10–13 digit angka'),
      (bioLabel, 'Deskripsi toko maksimal 300 karakter'),
    ]) {
      expect(
        find.descendant(of: field(label), matching: find.text(message)),
        findsOneWidget,
      );
    }
    expect(profileRepo.updated, isNull);
  });

  testWidgets('menyimpan: tombol terkunci, lalu kembali ke S03 dengan '
      '"Profil disimpan" dan profil AuthProvider dimuat ulang', (tester) async {
    await openFromAccount(tester);
    await tester.enterText(field('Nama'), 'Pak Tani Baru');
    await tester.enterText(field(bioLabel), 'Sayur organik');

    profileRepo.gate = Completer();
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.bySemanticsLabel('Menyimpan'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    profileRepo.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsNothing);
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.text('Profil disimpan'), findsOneWidget);
    expect(find.text('Pak Tani Baru'), findsOneWidget);
    expect(profileRepo.updated, (
      id: farmerProfile.id,
      fullName: 'Pak Tani Baru',
      phone: farmerProfile.phone,
      bio: 'Sayur organik',
      photo: null,
    ));
    expect(auth.profile?.fullName, 'Pak Tani Baru');
    // Muat awal S03, refreshProfile, dan muat ulang S03 setelah kembali.
    expect(profileRepo.fetchCount, 3);
  });

  testWidgets('gagal menyimpan: pesan tampil dan isian tetap', (tester) async {
    await openFromAccount(tester);
    await tester.enterText(field('Nama'), 'Pak Tani Baru');

    profileRepo.error = const SocketException('Failed host lookup');
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
    expect(find.text('Pak Tani Baru'), findsOneWidget);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(auth.profile, isNull);
  });

  testWidgets('kembali: tanpa perubahan langsung, dengan perubahan '
      'menampilkan "Buang perubahan?"', (tester) async {
    await openFromAccount(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsNothing);

    await tester.tap(find.widgetWithText(ListTile, 'Edit Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Nama'), 'Pak Tani Baru');
    // Satu frame agar PopScope dibangun ulang dengan canPop: false.
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Buang perubahan?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text('Pak Tani Baru'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buang'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsNothing);
    expect(profileRepo.updated, isNull);
  });

  testWidgets('memuat data awal: skeleton, gagal dengan Coba lagi, lalu form', (
    tester,
  ) async {
    profileRepo
      ..error = const SocketException('Failed host lookup')
      ..gate = Completer();
    await tester.pumpWidget(withProviders(testApp(const EditProfileScreen())));
    await tester.pump();
    expect(find.byType(SkeletonDetail), findsOneWidget);

    profileRepo.gate!.complete();
    await tester.pump();
    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);

    profileRepo.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    expect(find.text('Pak Tani'), findsOneWidget);
  });

  testWidgets('tanpa overflow di 360×640, lanskap, dan keyboard terbuka', (
    tester,
  ) async {
    await profiles.load();
    await pumpInEverySize(tester, withProviders(const EditProfileScreen()));
    expect(field('Nama'), findsOneWidget);
  });
}
