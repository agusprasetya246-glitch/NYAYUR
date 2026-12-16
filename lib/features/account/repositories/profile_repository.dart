import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';

/// Membaca dan mengubah profil di tabel `profiles`, serta foto profil di
/// bucket `avatars`.
class ProfileRepository {
  const ProfileRepository(this._client);

  final SupabaseClient _client;

  static const _columns =
      'id, role, full_name, phone, avatar_path, bio, pickup_locations(landmark)';

  /// `null` jika profil tidak ada, misalnya akun dibuat lewat dashboard tanpa
  /// metadata pendaftaran.
  Future<Profile?> fetch(String id) async {
    final row = await _client
        .from('profiles')
        .select(_columns)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  /// Mengubah kolom yang diizinkan GRANT (ARCHITECTURE 4.6) dan mengembalikan
  /// profil hasil update dalam permintaan yang sama. [photo] yang sudah
  /// dikompres diunggah lebih dulu ke `<id>/<waktu>.jpg`.
  Future<Profile> update(
    String id, {
    required String fullName,
    required String phone,
    required String bio,
    Uint8List? photo,
  }) async {
    final values = <String, Object?>{
      'full_name': fullName.trim(),
      'phone': phone.trim(),
      'bio': bio.trim().isEmpty ? null : bio.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (photo != null) {
      // Nama file selalu baru agar HP tidak menampilkan foto lama dari cache.
      final path = '$id/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _client.storage
          .from('avatars')
          .uploadBinary(
            path,
            photo,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      values['avatar_path'] = path;
    }
    final row = await _client
        .from('profiles')
        .update(values)
        .eq('id', id)
        .select(_columns)
        .single();
    return Profile.fromJson(row);
  }

  /// URL publik foto profil; bucket `avatars` bersifat publik.
  String avatarUrl(String path) =>
      _client.storage.from('avatars').getPublicUrl(path);
}
