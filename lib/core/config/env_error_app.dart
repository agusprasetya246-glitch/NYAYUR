import 'package:flutter/material.dart';

import 'app_info.dart';

/// Aplikasi pengganti yang tampil jika nilai env belum diisi, misalnya karena
/// aplikasi dijalankan tanpa `--dart-define-from-file`.
///
/// Hanya menampilkan nama kunci, tidak pernah nilainya.
class EnvErrorApp extends StatelessWidget {
  const EnvErrorApp({super.key, required this.missingKeys});

  final List<String> missingKeys;

  static const String runCommand =
      r'flutter run --dart-define-from-file=..\nyayur.env';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      home: _EnvErrorScreen(missingKeys: missingKeys),
    );
  }
}

class _EnvErrorScreen extends StatelessWidget {
  const _EnvErrorScreen({required this.missingKeys});

  final List<String> missingKeys;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.settings_outlined,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Konfigurasi belum lengkap',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text('Nilai berikut belum diisi:'),
              const SizedBox(height: 8),
              for (final key in missingKeys) Text('• $key'),
              const SizedBox(height: 16),
              const Text(
                'Salin env.example menjadi ..\\nyayur.env, isi nilainya, '
                'lalu jalankan aplikasi dengan:',
              ),
              const SizedBox(height: 8),
              SelectableText(
                EnvErrorApp.runCommand,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
