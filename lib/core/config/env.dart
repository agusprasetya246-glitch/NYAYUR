/// Nilai konfigurasi yang dibaca dari `--dart-define-from-file=..\nyayur.env`.
///
/// Hanya file ini yang membaca nilai env (ARCHITECTURE 4.7). Nilainya tidak
/// pernah ditulis di repository; lihat `env.example` untuk nama kuncinya.
class Env {
  const Env._();

  static const String urlKey = 'SUPABASE_URL';
  static const String anonKeyKey = 'SUPABASE_ANON_KEY';

  static const String supabaseUrl = String.fromEnvironment(urlKey);

  /// Kunci publik klien (anon/publishable), bukan service_role key.
  static const String supabaseAnonKey = String.fromEnvironment(anonKeyKey);

  /// Nama kunci yang nilainya masih kosong.
  static List<String> missingKeys({
    String url = supabaseUrl,
    String anonKey = supabaseAnonKey,
  }) {
    return [
      if (url.isEmpty) urlKey,
      if (anonKey.isEmpty) anonKeyKey,
    ];
  }

  static bool get isConfigured => missingKeys().isEmpty;
}
