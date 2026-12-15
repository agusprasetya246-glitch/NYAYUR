import 'dart:async';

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
/// [profile] atau melempar [error].
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([this.profile]);

  Profile? profile;
  Object? error;
  Completer<void>? gate;
  var fetchCount = 0;

  @override
  Future<Profile?> fetch(String id) async {
    fetchCount++;
    await gate?.future;
    if (error case final error?) throw error;
    return profile;
  }

  @override
  String avatarUrl(String path) => 'https://contoh.test/avatars/$path';
}
