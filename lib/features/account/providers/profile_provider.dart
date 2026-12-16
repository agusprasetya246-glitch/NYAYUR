import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/utils/network_error.dart';

import '../models/profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';

/// Profil pengguna aktif untuk S03 dan S04. Tanpa [profile] dan tanpa [error]
/// berarti sedang memuat.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._auth, this._profiles);

  final AuthRepository _auth;
  final ProfileRepository _profiles;

  Profile? _profile;
  Object? _error;
  bool _saving = false;

  /// Profil akun sebelumnya disaring, agar tidak tampil setelah berganti akun
  /// sebelum [load] selesai.
  Profile? get profile => _profile?.id == _auth.currentUserId ? _profile : null;
  Object? get error => _error;
  String? get email => _auth.currentUserEmail;

  /// Penyimpanan S04 sedang diproses; tombol Simpan dikunci.
  bool get saving => _saving;

  String? get avatarUrl => switch (profile?.avatarPath) {
    final path? => _profiles.avatarUrl(path),
    null => null,
  };

  Future<void> load() async {
    final id = _auth.currentUserId;
    if (id == null) return;
    _error = null;
    notifyListeners();
    try {
      _profile =
          await _profiles.fetch(id) ??
          (throw StateError('Profil tidak ditemukan'));
    } catch (error) {
      _error = error;
    }
    notifyListeners();
  }

  /// Mengembalikan pesan gagal untuk S04, atau `null` jika tersimpan.
  Future<String?> save({
    required String fullName,
    required String phone,
    required String bio,
    Uint8List? photo,
  }) async {
    _saving = true;
    notifyListeners();
    String? message;
    try {
      // S03 dan S04 langsung menampilkan data baru tanpa menunggu muat ulang.
      _profile = await _profiles.update(
        _auth.currentUserId!,
        fullName: fullName,
        phone: phone,
        bio: bio,
        photo: photo,
      );
    } catch (error) {
      message = switch (error) {
        _ when isNetworkError(error) => 'Tidak ada koneksi internet',
        StorageException() => 'Gagal mengunggah foto, coba lagi',
        _ => 'Gagal menyimpan profil, coba lagi',
      };
    }
    _saving = false;
    notifyListeners();
    return message;
  }
}
