import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/config/app_info.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/widgets/error_view.dart';

import '../providers/auth_provider.dart';

/// Splash: tampil selama profil sesi tersimpan dimuat. Router mengarahkan ke
/// beranda sesuai peran setelah profil diterima (ARCHITECTURE 2, Navigasi).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final error = auth.profileError;

    return Scaffold(
      body: SafeArea(
        child: error != null
            ? ErrorView(error: error, onRetry: auth.refreshProfile)
            : Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.eco, size: 64, color: theme.colorScheme.primary),
                    Text(
                      AppInfo.name,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: 'Memuat',
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
