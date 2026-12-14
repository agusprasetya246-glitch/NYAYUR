import 'package:flutter/painting.dart';

/// Semua warna aplikasi (ARCHITECTURE 3.1 dan 3.2). Hanya file ini yang boleh
/// menulis `Color(0x...)`; screen mengambil warna dari `Theme.of(context)`.
class AppColors {
  const AppColors._();

  static const Color leafGreen = Color(0xFF2E7D32);
  static const Color carrot = Color(0xFFE65100);
  static const Color tomato = Color(0xFFC62828);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color sackCream = Color(0xFFFAF8F2);

  // Badge status pesanan (3.2): latar pucat (Light) dan teks gelap (Dark).
  static const Color cornLight = Color(0xFFFFF4D6);
  static const Color cornDark = Color(0xFF7A5600);
  static const Color eggplantLight = Color(0xFFF3E5F5);
  static const Color eggplantDark = Color(0xFF4A148C);
  static const Color carrotLight = Color(0xFFFFF3E0);
  static const Color carrotDark = Color(0xFFBF360C);
  static const Color greenLight = Color(0xFFE8F5E9);
  static const Color greenDark = Color(0xFF1B5E20);
  static const Color tomatoLight = Color(0xFFFFEBEE);
  static const Color tomatoDark = Color(0xFFB71C1C);
}
