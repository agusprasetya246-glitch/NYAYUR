import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';

/// Membaca profil dari tabel `profiles`. Penyimpanan profil dan foto
/// (bucket `avatars`) ditambahkan di S04.
class ProfileRepository {
  const ProfileRepository(this._client);

  final SupabaseClient _client;

  /// `null` jika profil tidak ada, misalnya akun dibuat lewat dashboard tanpa
  /// metadata pendaftaran.
  Future<Profile?> fetch(String id) async {
    final row = await _client
        .from('profiles')
        .select(
          'id, role, full_name, phone, avatar_path, bio, '
          'pickup_locations(landmark)',
        )
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  /// URL publik foto profil; bucket `avatars` bersifat publik.
  String avatarUrl(String path) =>
      _client.storage.from('avatars').getPublicUrl(path);
}
