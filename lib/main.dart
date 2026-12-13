import 'package:flutter/material.dart';

import 'package:nyayur/core/config/app_info.dart';
import 'package:nyayur/core/config/env.dart';
import 'package:nyayur/core/config/env_error_app.dart';
import 'package:nyayur/core/config/supabase_init.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final missingKeys = Env.missingKeys();
  if (missingKeys.isNotEmpty) {
    runApp(EnvErrorApp(missingKeys: missingKeys));
    return;
  }

  await initSupabase();
  runApp(const NyayurApp());
}

/// Akar aplikasi. Tema dipasang di T03 dan router di T05.
class NyayurApp extends StatelessWidget {
  const NyayurApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      home: _StartScreen(),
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
