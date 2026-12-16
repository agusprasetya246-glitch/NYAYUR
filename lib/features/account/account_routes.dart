import 'package:go_router/go_router.dart';

import 'package:nyayur/core/router/app_routes.dart';

import 'screens/about_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/splash_screen.dart';

/// Rute non-tab Modul 1, digabung di `AppRouter` dan tampil di atas shell.
/// Path diambil dari `AppRoutes`; rute tab dipasang di shell.
final accountRoutes = <GoRoute>[
  GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
  GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
  GoRoute(path: AppRoutes.register, builder: (_, _) => const RegisterScreen()),
  GoRoute(
    path: AppRoutes.editProfile,
    builder: (_, _) => const EditProfileScreen(),
  ),
  GoRoute(path: AppRoutes.about, builder: (_, _) => const AboutScreen()),
];
