import 'package:supabase_flutter/supabase_flutter.dart';

import 'env.dart';

/// Menginisialisasi Supabase dengan nilai dari [Env].
///
/// Dipanggil sekali di `main()` setelah [Env.isConfigured] dipastikan benar.
/// `publishableKey` adalah nama baru untuk parameter `anonKey` yang sudah
/// usang; nilainya tetap kunci publik klien dari `SUPABASE_ANON_KEY`.
Future<void> initSupabase() async {
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );
}
