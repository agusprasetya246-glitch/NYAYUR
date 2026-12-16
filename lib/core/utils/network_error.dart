import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Benar jika [error] berasal dari gagal jaringan: Database dan Storage
/// melempar SocketException dari paket http, Auth membungkusnya sebagai
/// [AuthRetryableFetchException] tanpa status code.
bool isNetworkError(Object error) =>
    error is SocketException ||
    error is AuthRetryableFetchException && error.statusCode == null;
