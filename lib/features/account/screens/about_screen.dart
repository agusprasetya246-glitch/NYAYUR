import 'package:flutter/material.dart';

import 'package:nyayur/core/config/app_info.dart';
import 'package:nyayur/core/theme/app_spacing.dart';

/// Nama dan NIM anggota tim, sesuai tabel tim di `docs/input/ide.md`.
const _team = [
  ('Agus Prasetya', '2415051039'),
  ('I Wayan Agus Wredhi Putra', '2415051007'),
  ('Ni Putu Sapna Maharani', '2415051024'),
  ('Putu Krisna Wiryatama', '2415051099'),
];

/// Tentang Aplikasi, dibuka dari S03 (ARCHITECTURE 8).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Aplikasi')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Icon(Icons.eco, size: 64, color: theme.colorScheme.primary),
          Text(
            AppInfo.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          Text('Versi ${AppInfo.version}', textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Nyayur mempertemukan petani sayur skala kecil dengan pembeli di '
            'sekitarnya. Petani menjual dengan harga sendiri, sedangkan '
            'pembeli memesan, mengambil sendiri di lokasi pengambilan, dan '
            'membayar tunai.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Tim Pengembang', style: theme.textTheme.titleMedium),
          for (final (name, nim) in _team)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline),
              title: Text(name),
              subtitle: Text('NIM $nim'),
            ),
        ],
      ),
    );
  }
}
