import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/account/screens/register_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/widgets/test_app.dart';
import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_profile_repository.dart';

void main() {
  late FakeAuthRepository authRepo;
  late AuthProvider auth;

  setUp(() {
    authRepo = FakeAuthRepository(signedInId: buyerProfile.id);
    auth = AuthProvider(authRepo, FakeProfileRepository(buyerProfile));
  });

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  /// Layar tinggi agar seluruh form terlihat tanpa scroll.
  Future<void> pumpScreen(WidgetTester tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1200);
    await tester.pumpWidget(
      testApp(
        ChangeNotifierProvider.value(
          value: auth,
          child: const RegisterScreen(),
        ),
      ),
    );
  }

  Future<void> fillAndSubmit(
    WidgetTester tester, {
    String phone = '081234567890',
    String password = 'rahasia123',
    String confirm = 'rahasia123',
  }) async {
    await tester.tap(find.text('Pembeli'));
    await tester.enterText(field('Nama'), 'Budi Pembeli');
    await tester.enterText(field('Nomor HP'), phone);
    await tester.enterText(field('Email'), 'b1@contoh.id');
    await tester.enterText(field('Password'), password);
    await tester.enterText(field('Konfirmasi password'), confirm);
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pump();
  }

  testWidgets('peran dan semua field wajib diisi', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pump();

    expect(find.text('Peran wajib dipilih'), findsOneWidget);
    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('Nomor HP wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(authRepo.signUpData, isNull);
  });

  testWidgets('HP tidak diawali 08, password 7 karakter, konfirmasi beda', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fillAndSubmit(
      tester,
      phone: '0712345678',
      password: 'rahasia',
      confirm: 'rahasia1',
    );

    expect(find.text('Nomor HP diawali 08, 10–13 digit angka'), findsOneWidget);
    expect(find.text('Password minimal 8 karakter'), findsOneWidget);
    expect(find.text('Konfirmasi password tidak sama'), findsOneWidget);
    expect(authRepo.signUpData, isNull);
  });

  testWidgets(
    'daftar mengirim peran yang dipilih; tombol terkunci saat memproses',
    (tester) async {
      authRepo.gate = Completer();
      await pumpScreen(tester);

      await fillAndSubmit(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      authRepo.gate!.complete();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(authRepo.signUpData?['role'], UserRole.buyer);
      expect(authRepo.signUpData?['phone'], '081234567890');
    },
  );

  testWidgets(
    'email terdaftar tampil di bawah field email, hilang saat diubah',
    (tester) async {
      authRepo.error = const AuthApiException(
        'User already registered',
        statusCode: '422',
        code: 'user_already_exists',
      );
      await pumpScreen(tester);

      await fillAndSubmit(tester);
      await tester.pump();
      final message = find.descendant(
        of: field('Email'),
        matching: find.text('Email sudah terdaftar'),
      );
      expect(message, findsOneWidget);

      await tester.enterText(field('Email'), 'b2@contoh.id');
      await tester.pump();
      expect(find.text('Email sudah terdaftar'), findsNothing);
    },
  );

  testWidgets('gagal koneksi menampilkan "Tidak ada koneksi internet"', (
    tester,
  ) async {
    authRepo.error = AuthRetryableFetchException();
    await pumpScreen(tester);

    await fillAndSubmit(tester);
    await tester.pump();
    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
  });

  testWidgets('tanpa overflow di 360×640, lanskap, dan keyboard terbuka', (
    tester,
  ) async {
    await pumpInEverySize(
      tester,
      ChangeNotifierProvider.value(value: auth, child: const RegisterScreen()),
    );
  });
}
