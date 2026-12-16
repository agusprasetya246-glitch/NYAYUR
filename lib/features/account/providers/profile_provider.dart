import 'package:flutter/foundation.dart';

import '../models/profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';

/// Profil pengguna aktif untuk S03. Tanpa [profile] dan tanpa [error] berarti
/// sedang memuat.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._auth, this._profiles);

  final AuthRepository _auth;
  final ProfileRepository _profiles;

  Profile? _profile;
  Object? _error;

  /// Profil akun sebelumnya disaring, agar tidak tampil setelah berganti akun
  /// sebelum [load] selesai.
  Profile? get profile => _profile?.id == _auth.currentUserId ? _profile : null;
  Object? get error => _error;
  String? get email => _auth.currentUserEmail;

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
}
