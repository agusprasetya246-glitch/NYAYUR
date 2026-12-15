import 'package:nyayur/core/data/user_role.dart';

/// Baris `profiles` milik pengguna, beserta patokan lokasi pengambilan
/// (khusus petani) dari `pickup_locations(landmark)` (ARCHITECTURE 5.3).
class Profile {
  const Profile({
    required this.id,
    required this.role,
    required this.fullName,
    required this.phone,
    this.avatarPath,
    this.bio,
    this.pickupLandmark,
  });

  final String id;
  final UserRole role;
  final String fullName;
  final String phone;
  final String? avatarPath;
  final String? bio;

  /// `null` jika petani belum mengisi lokasi pengambilan, dan selalu `null`
  /// untuk pembeli.
  final String? pickupLandmark;

  /// Relasi `pickup_locations` satu-ke-satu (PK sekaligus FK), sehingga
  /// PostgREST mengirimnya sebagai objek atau `null`, bukan daftar.
  factory Profile.fromJson(Map<String, dynamic> json) {
    final pickup = json['pickup_locations'] as Map<String, dynamic>?;
    return Profile(
      id: json['id'] as String,
      role: UserRole.values.byName(json['role'] as String),
      fullName: json['full_name'] as String,
      phone: json['phone'] as String,
      avatarPath: json['avatar_path'] as String?,
      bio: json['bio'] as String?,
      pickupLandmark: pickup?['landmark'] as String?,
    );
  }
}
