import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';

import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';

/// S03 Akun Saya. Setelah keluar, router membuka S01 dan `CartProvider`
/// menghapus cache keranjang sendiri (ARCHITECTURE 5.3).
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(context.read<ProfileProvider>().load);
  }

  Future<void> _openEditProfile() async {
    await context.push(AppRoutes.editProfile);
    if (mounted) await context.read<ProfileProvider>().load();
  }

  Future<void> _signOut() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu perlu masuk lagi untuk memakai Nyayur.',
      confirmLabel: 'Keluar',
    );
    if (confirmed && mounted) await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Akun Saya')),
      body: switch ((provider.error, provider.profile)) {
        (final error?, _) => ErrorView(error: error, onRetry: provider.load),
        (_, null) => const SkeletonDetail(),
        (_, final profile?) => _buildContent(context, provider, profile),
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProfileProvider provider,
    Profile profile,
  ) {
    final theme = Theme.of(context);
    final avatarUrl = provider.avatarUrl;
    final error = theme.colorScheme.error;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            children: [
              CircleAvatar(
                radius: 40,
                foregroundImage: avatarUrl == null
                    ? null
                    : NetworkImage(avatarUrl),
                // Foto gagal dimuat (misalnya offline): inisial tetap tampil.
                onForegroundImageError: avatarUrl == null ? null : (_, _) {},
                child: Text(
                  _initials(profile.fullName),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                profile.fullName,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              Text(
                profile.role.label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ListTile(
          leading: const Icon(Icons.email_outlined),
          title: const Text('Email'),
          subtitle: Text(provider.email ?? ''),
        ),
        ListTile(
          leading: const Icon(Icons.phone_outlined),
          title: const Text('Nomor HP'),
          subtitle: Text(profile.phone),
        ),
        if (profile.role == UserRole.farmer)
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Patokan lokasi pengambilan'),
            subtitle: Text(profile.pickupLandmark ?? 'Belum diisi'),
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: const Text('Edit Profil'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _openEditProfile,
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('Tentang Aplikasi'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.about),
        ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Keluar'),
          iconColor: error,
          textColor: error,
          onTap: _signOut,
        ),
      ],
    );
  }
}

/// Huruf awal dua kata pertama, misalnya "Budi Pembeli" menjadi "BP".
String _initials(String name) => name
    .split(' ')
    .where((word) => word.isNotEmpty)
    .take(2)
    .map((word) => word.characters.first.toUpperCase())
    .join();
