import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/utils/network_error.dart';

import '../models/profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';

/// Sesi, profil, dan peran pengguna aktif; dipakai semua modul dan router
/// untuk pengalihan (ARCHITECTURE 5.3).
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._profiles);

  final AuthRepository _auth;
  final ProfileRepository _profiles;

  /// Ditampilkan S02 di bawah field email.
  static const emailTakenMessage = 'Email sudah terdaftar';
  static const profileNotFoundMessage =
      'Profil akun tidak ditemukan. Hubungi admin tim.';

  Profile? _profile;
  Object? _profileError;
  String? _notice;
  bool _busy = false;

  /// Ada sesi tersimpan. Jika [profile] masih `null`, profil sedang dimuat
  /// atau gagal dimuat ([profileError]), dan router membuka Splash.
  bool get isSignedIn => _auth.currentUserId != null;

  Profile? get profile => _profile;
  UserRole? get role => _profile?.role;
  bool get hasPickupLocation => _profile?.pickupLandmark != null;

  /// Error terakhir saat memuat profil, untuk Splash.
  Object? get profileError => _profileError;

  /// Pesan untuk S01 setelah sesi diakhiri karena profil tidak ditemukan.
  String? get notice => _notice;

  /// Masuk atau daftar sedang diproses; tombol dikunci.
  bool get busy => _busy;

  /// Mengembalikan pesan kesalahan untuk S01, atau `null` jika berhasil.
  Future<String?> signIn({required String email, required String password}) =>
      _submit(() => _auth.signIn(email: email, password: password));

  /// Mengembalikan pesan kesalahan untuk S02, atau `null` jika berhasil.
  Future<String?> signUp({
    required UserRole role,
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) => _submit(
    () => _auth.signUp(
      role: role,
      fullName: fullName,
      phone: phone,
      email: email,
      password: password,
    ),
  );

  Future<void> signOut() async {
    await _auth.signOut();
    _profile = null;
    _profileError = null;
    notifyListeners();
  }

  /// Memuat ulang profil sesi aktif: saat aplikasi dibuka, dari Splash, dan
  /// setelah S08 menyimpan lokasi.
  Future<void> refreshProfile() async {
    // Splash kembali ke tampilan memuat selama memuat ulang, jadi Coba lagi
    // tidak terkirim dua kali.
    _profileError = null;
    notifyListeners();
    await _loadProfile();
    notifyListeners();
  }

  Future<String?> _submit(Future<void> Function() action) async {
    _busy = true;
    _notice = null;
    notifyListeners();
    String? message;
    try {
      await action();
      await _loadProfile();
    } catch (error) {
      message = _messageFor(error);
    }
    _busy = false;
    notifyListeners();
    return message ?? _notice;
  }

  Future<void> _loadProfile() async {
    final id = _auth.currentUserId;
    if (id == null) return;
    try {
      _profile = await _profiles.fetch(id);
      _profileError = null;
    } catch (error) {
      _profileError = error;
      return;
    }
    if (_profile == null) {
      _notice = profileNotFoundMessage;
      await _auth.signOut();
    }
  }

  static String _messageFor(Object error) => switch (error) {
    AuthApiException(code: 'invalid_credentials') =>
      'Email atau password salah',
    AuthApiException(code: 'user_already_exists' || 'email_exists') =>
      emailTakenMessage,
    _ when isNetworkError(error) => 'Tidak ada koneksi internet',
    _ => 'Gagal memproses, coba lagi',
  };
}
