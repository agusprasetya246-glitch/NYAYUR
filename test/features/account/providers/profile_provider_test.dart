import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/features/account/providers/profile_provider.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_profile_repository.dart';

void main() {
  late FakeAuthRepository authRepo;
  late FakeProfileRepository profileRepo;
  late ProfileProvider provider;

  setUp(() {
    authRepo = FakeAuthRepository(
      currentUserId: farmerProfile.id,
      currentUserEmail: 'p1@contoh.id',
    );
    profileRepo = FakeProfileRepository(farmerProfile);
    provider = ProfileProvider(authRepo, profileRepo);
  });

  test('memuat profil dan email sesi aktif; URL foto jika ada', () async {
    await provider.load();
    expect(provider.profile, farmerProfile);
    expect(provider.error, isNull);
    expect(provider.email, 'p1@contoh.id');
    expect(provider.avatarUrl, isNull);

    profileRepo.profile = farmerWithPhotoProfile;
    await provider.load();
    expect(
      provider.avatarUrl,
      'https://contoh.test/avatars/farmer-1/avatar.jpg',
    );
  });

  test('gagal memuat menyimpan error; memuat ulang menghapusnya', () async {
    profileRepo.error = const SocketException('Failed host lookup');
    await provider.load();
    expect(provider.error, isA<SocketException>());
    expect(provider.profile, isNull);

    profileRepo.error = null;
    await provider.load();
    expect(provider.error, isNull);
    expect(provider.profile, farmerProfile);
  });

  test('profil tidak ditemukan dianggap gagal memuat', () async {
    profileRepo.profile = null;
    await provider.load();
    expect(provider.error, isA<StateError>());
  });

  test('memuat ulang akun yang sama tetap menampilkan profil, '
      'ganti akun tidak menampilkan profil sebelumnya', () async {
    await provider.load();
    profileRepo.gate = Completer();
    final reload = provider.load();
    expect(provider.profile, farmerProfile);
    profileRepo.gate!.complete();
    await reload;

    authRepo.currentUserId = buyerProfile.id;
    // S03 dibangun sekali sebelum load() berjalan.
    expect(provider.profile, isNull);
    profileRepo
      ..profile = buyerProfile
      ..gate = Completer();
    final switchAccount = provider.load();
    expect(provider.profile, isNull);
    profileRepo.gate!.complete();
    await switchAccount;
    expect(provider.profile, buyerProfile);
  });
}
