import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/data/user_role.dart';

/// Masuk, daftar, keluar, dan sesi aktif lewat Supabase Auth (AK-01).
class AuthRepository {
  const AuthRepository(this._auth);

  final GoTrueClient _auth;

  /// ID pengguna dari sesi yang tersimpan di perangkat, `null` jika belum
  /// masuk.
  String? get currentUserId => _auth.currentUser?.id;

  /// Email tidak disimpan di `profiles`, jadi dibaca dari sesi Auth.
  String? get currentUserEmail => _auth.currentUser?.email;

  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithPassword(email: email.trim(), password: password);

  /// Metadata dibaca trigger `handle_new_user` untuk membuat profil
  /// (ARCHITECTURE 4.4.1). Confirm email dimatikan, jadi sesi langsung aktif.
  Future<void> signUp({
    required UserRole role,
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) => _auth.signUp(
    email: email.trim(),
    password: password,
    data: {
      'role': role.name,
      'full_name': fullName.trim(),
      'phone': phone.trim(),
    },
  );

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on AuthRetryableFetchException {
      // Sesi di perangkat sudah dihapus sebelum permintaan ke server, jadi
      // gagal jaringan tidak menghalangi keluar.
    }
  }
}
