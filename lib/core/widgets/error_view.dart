import 'dart:io';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'empty_view.dart';

/// Kondisi gagal koneksi dengan tombol Coba lagi (ARCHITECTURE 2).
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  /// Error yang ditangkap provider; menentukan pesan yang tampil.
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, message) = switch (error) {
      // Gagal jaringan: Database dan Storage melempar SocketException dari
      // paket http, Auth membungkusnya tanpa status code.
      SocketException() || AuthRetryableFetchException(statusCode: null) => (
        Icons.wifi_off_rounded,
        'Tidak ada koneksi internet',
      ),
      _ => (Icons.cloud_off_rounded, 'Gagal memuat data'),
    };
    return EmptyView(
      icon: icon,
      message: message,
      actionLabel: 'Coba lagi',
      onAction: onRetry,
    );
  }
}
