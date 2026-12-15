import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/account/screens/login_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/widgets/test_app.dart';
import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_profile_repository.dart';

void main() {
  late FakeAuthRepository authRepo;
  late FakeProfileRepository profileRepo;
  late AuthProvider auth;

  setUp(() {
    authRepo = FakeAuthRepository(signedInId: buyerProfile.id);
    profileRepo = FakeProfileRepository(buyerProfile);
    auth = AuthProvider(authRepo, profileRepo);
  });

  Widget screen() =>
      ChangeNotifierProvider.value(value: auth, child: const LoginScreen());

  Future<void> submit(
    WidgetTester tester, {
    String email = 'b1@contoh.id',
  }) async {
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), email);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pump();
  }

  testWidgets('email dan password wajib, email harus valid', (tester) async {
    await tester.pumpWidget(testApp(screen()));

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pump();
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);

    await submit(tester, email: 'bukan-email');
    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(authRepo.signInCount, 0);
  });

  testWidgets('memproses: tombol terkunci dengan indikator putar', (
    tester,
  ) async {
    authRepo.gate = Completer();
    await tester.pumpWidget(testApp(screen()));

    await submit(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    authRepo.gate!.complete();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(authRepo.signInCount, 1);
  });

  testWidgets('password salah: pesan tampil dan isian tetap ada', (
    tester,
  ) async {
    authRepo.error = const AuthApiException(
      'Invalid login credentials',
      statusCode: '400',
      code: 'invalid_credentials',
    );
    await tester.pumpWidget(testApp(screen()));

    await submit(tester);
    await tester.pump();
    expect(find.text('Email atau password salah'), findsOneWidget);
    expect(find.text('b1@contoh.id'), findsOneWidget);
  });

  testWidgets('gagal koneksi menampilkan "Tidak ada koneksi internet"', (
    tester,
  ) async {
    authRepo.error = AuthRetryableFetchException();
    await tester.pumpWidget(testApp(screen()));

    await submit(tester);
    await tester.pump();
    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
  });

  testWidgets('profil tidak ditemukan saat aplikasi dibuka tampil di S01', (
    tester,
  ) async {
    authRepo.currentUserId = 'tanpa-profil';
    profileRepo.profile = null;
    await auth.refreshProfile();

    await tester.pumpWidget(testApp(screen()));
    expect(find.text(AuthProvider.profileNotFoundMessage), findsOneWidget);
  });

  testWidgets('tombol mata menampilkan dan menyembunyikan password', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(screen()));
    EditableText password() => tester.widget<EditableText>(
      find.descendant(
        of: find.widgetWithText(TextFormField, 'Password'),
        matching: find.byType(EditableText),
      ),
    );

    expect(password().obscureText, isTrue);
    await tester.tap(find.byTooltip('Tampilkan password'));
    await tester.pump();
    expect(password().obscureText, isFalse);
  });

  testWidgets('tanpa overflow di 360×640, lanskap, dan keyboard terbuka', (
    tester,
  ) async {
    await pumpInEverySize(tester, screen());
  });
}
