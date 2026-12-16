import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/account/models/profile.dart';

void main() {
  test('fromJson petani membaca patokan dari pickup_locations', () {
    final profile = Profile.fromJson({
      'id': 'farmer-1',
      'role': 'farmer',
      'full_name': 'Pak Tani',
      'phone': '081298765432',
      'avatar_path': 'farmer-1/foto.jpg',
      'bio': 'Sayur organik',
      'pickup_locations': {'landmark': 'Depan balai desa'},
    });

    expect(profile.id, 'farmer-1');
    expect(profile.role, UserRole.farmer);
    expect(profile.fullName, 'Pak Tani');
    expect(profile.phone, '081298765432');
    expect(profile.avatarPath, 'farmer-1/foto.jpg');
    expect(profile.bio, 'Sayur organik');
    expect(profile.pickupLandmark, 'Depan balai desa');
  });

  test('fromJson tanpa lokasi pengambilan dan kolom opsional', () {
    final profile = Profile.fromJson({
      'id': 'buyer-1',
      'role': 'buyer',
      'full_name': 'Budi Pembeli',
      'phone': '081234567890',
      'avatar_path': null,
      'bio': null,
      'pickup_locations': null,
    });

    expect(profile.role, UserRole.buyer);
    expect(profile.avatarPath, isNull);
    expect(profile.bio, isNull);
    expect(profile.pickupLandmark, isNull);
  });
}
