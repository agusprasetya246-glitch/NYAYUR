import 'dart:async';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/account/repositories/auth_repository.dart';

/// Supabase Auth tiruan. Masuk dan daftar melempar [error] jika diisi, dan
/// menunggu [gate] jika diisi, sebelum sesi [signedInId] aktif.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.currentUserId,
    this.signedInId = 'user-1',
    this.currentUserEmail,
  });

  @override
  String? currentUserId;

  @override
  String? currentUserEmail;

  final String signedInId;
  Object? error;
  Completer<void>? gate;
  var signInCount = 0;

  /// Argumen daftar terakhir, untuk memeriksa metadata pendaftaran.
  Map<String, Object>? signUpData;

  @override
  Future<void> signIn({required String email, required String password}) {
    signInCount++;
    return _startSession();
  }

  @override
  Future<void> signUp({
    required UserRole role,
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) {
    signUpData = {
      'role': role,
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'password': password,
    };
    return _startSession();
  }

  @override
  Future<void> signOut() async => currentUserId = null;

  Future<void> _startSession() async {
    await gate?.future;
    if (error case final error?) throw error;
    currentUserId = signedInId;
  }
}
