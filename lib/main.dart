import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/config/app_info.dart';
import 'package:nyayur/core/config/env.dart';
import 'package:nyayur/core/config/env_error_app.dart';
import 'package:nyayur/core/config/supabase_init.dart';
import 'package:nyayur/core/router/app_router.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/features/account/account_providers.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/catalog/catalog_providers.dart';
import 'package:nyayur/features/farmer_products/farmer_products_providers.dart';
import 'package:nyayur/features/orders/orders_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final missingKeys = Env.missingKeys();
  if (missingKeys.isNotEmpty) {
    runApp(EnvErrorApp(missingKeys: missingKeys));
    return;
  }

  await initSupabase();
  await initializeDateFormatting('id_ID');

  runApp(
    MultiProvider(
      providers: [
        ...accountProviders,
        ...farmerProductsProviders,
        ...catalogProviders,
        ...ordersProviders,
      ],
      child: const NyayurApp(),
    ),
  );
}

/// Akar aplikasi; memegang router selama aplikasi hidup. Membutuhkan
/// [AuthProvider] di atasnya.
class NyayurApp extends StatefulWidget {
  const NyayurApp({super.key});

  @override
  State<NyayurApp> createState() => _NyayurAppState();
}

class _NyayurAppState extends State<NyayurApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.create(context.read<AuthProvider>());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _router,
    );
  }
}
