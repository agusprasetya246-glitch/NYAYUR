import 'dart:async';
import 'dart:typed_data';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/account/models/profile.dart';
import 'package:nyayur/features/account/repositories/profile_repository.dart';

const buyerProfile = Profile(
  id: 'buyer-1',
  role: UserRole.buyer,
  fullName: 'Budi Pembeli',
  phone: '081234567890',
);

const farmerProfile = Profile(
  id: 'farmer-1',
  role: UserRole.farmer,
  fullName: 'Pak Tani',
  phone: '081298765432',
  pickupLandmark: 'Depan balai desa',
);

/// Petani dengan foto profil di bucket `avatars`.
const farmerWithPhotoProfile = Profile(
  id: 'farmer-1',
  role: UserRole.farmer,
  fullName: 'Pak Tani',
  phone: '081298765432',
  avatarPath: 'farmer-1/avatar.jpg',
  pickupLandmark: 'Depan balai desa',
);

/// Petani yang belum mengisi lokasi pengambilan.
const newFarmerProfile = Profile(
  id: 'farmer-2',
  role: UserRole.farmer,
  fullName: 'Petani Baru',
  phone: '081311112222',
);

/// Tabel `profiles` tiruan: menunggu [gate] jika diisi, lalu mengembalikan
/// [profile] atau melempar [error]. Perubahan terakhir dicatat di [updated].
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([this.profile]);

  Profile? profile;
  Object? error;
  Completer<void>? gate;
  var fetchCount = 0;
  ({String id, String fullName, String phone, String bio, Uint8List? photo})?
  updated;

  @override
  Future<Profile?> fetch(String id) async {
    fetchCount++;
    await gate?.future;
    if (error case final error?) throw error;
    return profile;
  }

  /// Seperti server: [fetch] berikutnya ikut mengembalikan data hasil update.
  @override
  Future<Profile> update(
    String id, {
    required String fullName,
    required String phone,
    required String bio,
    Uint8List? photo,
  }) async {
    await gate?.future;
    if (error case final error?) throw error;
    updated = (
      id: id,
      fullName: fullName,
      phone: phone,
      bio: bio,
      photo: photo,
    );
    return profile = Profile(
      id: id,
      role: profile!.role,
      fullName: fullName,
      phone: phone,
      avatarPath: profile!.avatarPath,
      bio: bio,
      pickupLandmark: profile!.pickupLandmark,
    );
  }

  @override
  String avatarUrl(String path) => 'https://contoh.test/avatars/$path';
}
