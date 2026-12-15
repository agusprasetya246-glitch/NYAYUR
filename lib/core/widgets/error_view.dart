import 'package:flutter/material.dart';

import '../utils/network_error.dart';
import 'empty_view.dart';

/// Kondisi gagal koneksi dengan tombol Coba lagi (ARCHITECTURE 2).
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  /// Error yang ditangkap provider; menentukan pesan yang tampil.
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, message) = isNetworkError(error)
        ? (Icons.wifi_off_rounded, 'Tidak ada koneksi internet')
        : (Icons.cloud_off_rounded, 'Gagal memuat data');
    return EmptyView(
      icon: icon,
      message: message,
      actionLabel: 'Coba lagi',
      onAction: onRetry,
    );
  }
}
