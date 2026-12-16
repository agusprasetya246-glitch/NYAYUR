import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/features/account/providers/profile_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  test(
    'menyimpan: saving selama proses, nilai diteruskan ke repository',
    () async {
      final photo = Uint8List.fromList([1, 2, 3]);
      profileRepo.gate = Completer();
      final save = provider.save(
        fullName: 'Pak Tani Baru',
        phone: '081211112222',
        bio: 'Sayur organik',
        photo: photo,
      );
      expect(provider.saving, isTrue);

      profileRepo.gate!.complete();
      expect(await save, isNull);
      expect(provider.saving, isFalse);
      // Profil baru langsung dipakai dari hasil update, tanpa fetch.
      expect(provider.profile?.fullName, 'Pak Tani Baru');
      expect(profileRepo.fetchCount, 0);
      expect(profileRepo.updated, (
        id: farmerProfile.id,
        fullName: 'Pak Tani Baru',
        phone: '081211112222',
        bio: 'Sayur organik',
        photo: photo,
      ));
    },
  );

  test('gagal menyimpan mengembalikan pesan sesuai jenis error', () async {
    Future<String?> saveWith(Object error) {
      profileRepo.error = error;
      return provider.save(
        fullName: 'Pak Tani',
        phone: '081298765432',
        bio: '',
      );
    }

    expect(
      await saveWith(const SocketException('Failed host lookup')),
      'Tidak ada koneksi internet',
    );
    expect(
      await saveWith(const StorageException('Payload too large')),
      'Gagal mengunggah foto, coba lagi',
    );
    expect(
      await saveWith(const PostgrestException(message: 'check violation')),
      'Gagal menyimpan profil, coba lagi',
    );
    expect(provider.saving, isFalse);
    expect(profileRepo.updated, isNull);
  });
}
