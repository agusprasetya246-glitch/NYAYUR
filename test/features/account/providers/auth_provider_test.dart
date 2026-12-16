import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  Future<String?> signIn() =>
      auth.signIn(email: 'b1@contoh.id', password: 'rahasia123');

  test('masuk memuat profil dan peran; busy selama diproses', () async {
    authRepo.gate = Completer();
    final result = signIn();
    expect(auth.busy, isTrue);

    authRepo.gate!.complete();
    expect(await result, isNull);
    expect(auth.busy, isFalse);
    expect(auth.isSignedIn, isTrue);
    expect(auth.profile, buyerProfile);
    expect(auth.role, UserRole.buyer);
  });

  test('kesalahan masuk dan daftar dipetakan ke pesan', () async {
    for (final (error, message) in [
      (
        const AuthApiException(
          'Invalid login credentials',
          statusCode: '400',
          code: 'invalid_credentials',
        ),
        'Email atau password salah',
      ),
      (
        const AuthApiException(
          'User already registered',
          statusCode: '422',
          code: 'user_already_exists',
        ),
        'Email sudah terdaftar',
      ),
      (
        const AuthApiException(
          'Email address already exists',
          statusCode: '422',
          code: 'email_exists',
        ),
        'Email sudah terdaftar',
      ),
      (AuthRetryableFetchException(), 'Tidak ada koneksi internet'),
      (
        AuthRetryableFetchException(statusCode: '500'),
        'Gagal memproses, coba lagi',
      ),
    ]) {
      authRepo.error = error;
      expect(await signIn(), message, reason: '$error');
      expect(auth.isSignedIn, isFalse);
      expect(auth.busy, isFalse);
    }
  });

  test('daftar meneruskan metadata pendaftaran lalu memuat profil', () async {
    profileRepo.profile = newFarmerProfile;

    final result = await auth.signUp(
      role: UserRole.farmer,
      fullName: 'Petani Baru',
      phone: '081311112222',
      email: 'petani@contoh.id',
      password: 'rahasia123',
    );

    expect(result, isNull);
    expect(authRepo.signUpData, {
      'role': UserRole.farmer,
      'fullName': 'Petani Baru',
      'phone': '081311112222',
      'email': 'petani@contoh.id',
      'password': 'rahasia123',
    });
    expect(auth.role, UserRole.farmer);
    expect(auth.hasPickupLocation, isFalse);
  });

  test(
    'profil tidak ditemukan saat masuk mengakhiri sesi dengan pesan',
    () async {
      profileRepo.profile = null;

      expect(await signIn(), AuthProvider.profileNotFoundMessage);
      expect(auth.isSignedIn, isFalse);
      expect(auth.notice, AuthProvider.profileNotFoundMessage);

      // Percobaan berikutnya menghapus pesan lama.
      profileRepo.profile = buyerProfile;
      expect(await signIn(), isNull);
      expect(auth.notice, isNull);
    },
  );

  test(
    'gagal memuat profil setelah masuk menyimpan error untuk Splash',
    () async {
      profileRepo.error = const SocketException('Failed host lookup');

      expect(await signIn(), isNull);
      expect(auth.isSignedIn, isTrue);
      expect(auth.profile, isNull);
      expect(auth.profileError, isA<SocketException>());
    },
  );

  group('refreshProfile', () {
    test('tanpa sesi tidak memuat profil', () async {
      await auth.refreshProfile();

      expect(profileRepo.fetchCount, 0);
      expect(auth.isSignedIn, isFalse);
    });

    test('memulihkan profil petani dari sesi tersimpan', () async {
      authRepo.currentUserId = farmerProfile.id;
      profileRepo.profile = farmerProfile;

      await auth.refreshProfile();

      expect(auth.role, UserRole.farmer);
      expect(auth.hasPickupLocation, isTrue);
      expect(auth.profileError, isNull);
    });

    test('memuat ulang mengosongkan error lama selama diproses', () async {
      authRepo.currentUserId = buyerProfile.id;
      profileRepo.error = const SocketException('Failed host lookup');
      await auth.refreshProfile();
      expect(auth.profileError, isA<SocketException>());

      profileRepo
        ..error = null
        ..gate = Completer();
      final reload = auth.refreshProfile();
      expect(auth.profileError, isNull);

      profileRepo.gate!.complete();
      await reload;
      expect(auth.profile, buyerProfile);
    });

    test('profil hilang dari sesi tersimpan mengakhiri sesi', () async {
      authRepo.currentUserId = 'tanpa-profil';
      profileRepo.profile = null;

      await auth.refreshProfile();

      expect(auth.isSignedIn, isFalse);
      expect(auth.notice, AuthProvider.profileNotFoundMessage);
    });
  });

  test('keluar menghapus sesi dan profil', () async {
    await signIn();

    await auth.signOut();

    expect(auth.isSignedIn, isFalse);
    expect(auth.profile, isNull);
    expect(auth.role, isNull);
  });
}
