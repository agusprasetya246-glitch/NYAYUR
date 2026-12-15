import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/utils/network_error.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('gagal jaringan Database, Storage, dan Auth dikenali', () {
    expect(isNetworkError(const SocketException('Failed host lookup')), isTrue);
    expect(isNetworkError(AuthRetryableFetchException()), isTrue);
  });

  test('error server dan error lain bukan gagal jaringan', () {
    for (final error in [
      AuthRetryableFetchException(statusCode: '503'),
      const AuthApiException('Invalid login credentials', statusCode: '400'),
      const PostgrestException(message: 'JSON object requested'),
      Exception('respons tidak terduga'),
    ]) {
      expect(isNetworkError(error), isFalse, reason: '$error');
    }
  });
}
