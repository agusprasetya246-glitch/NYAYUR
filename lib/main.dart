import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:nyayur/core/config/app_info.dart';
import 'package:nyayur/core/config/env.dart';
import 'package:nyayur/core/config/env_error_app.dart';
import 'package:nyayur/core/config/supabase_init.dart';
import 'package:nyayur/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final missingKeys = Env.missingKeys();
  if (missingKeys.isNotEmpty) {
    runApp(EnvErrorApp(missingKeys: missingKeys));
    return;
  }

  await initSupabase();
  await initializeDateFormatting('id_ID');
  runApp(const NyayurApp());
}

/// Akar aplikasi. Router dipasang di T05.
class NyayurApp extends StatelessWidget {
  const NyayurApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const _StartScreen(),
    );
  }
}

/// Layar sementara sampai router dan placeholder screen dibuat di T05.
class _StartScreen extends StatelessWidget {
  const _StartScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          AppInfo.name,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
    );
  }
}
