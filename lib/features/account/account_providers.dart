import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'providers/auth_provider.dart';
import 'providers/profile_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/profile_repository.dart';

/// Provider Modul 1, digabung paling awal di `MultiProvider` (`lib/main.dart`).
final accountProviders = <SingleChildWidget>[
  ChangeNotifierProvider(
    create: (_) {
      final client = Supabase.instance.client;
      // Memulihkan profil dari sesi yang tersimpan saat aplikasi dibuka.
      return AuthProvider(
        AuthRepository(client.auth),
        ProfileRepository(client),
      )..refreshProfile();
    },
  ),
  ChangeNotifierProvider(
    create: (_) {
      final client = Supabase.instance.client;
      return ProfileProvider(
        AuthRepository(client.auth),
        ProfileRepository(client),
      );
    },
  ),
];
