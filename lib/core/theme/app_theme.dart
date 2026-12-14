import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tema Material 3 aplikasi, mode terang saja (ARCHITECTURE 3).
class AppTheme {
  const AppTheme._();

  static final ThemeData light = _buildLight();

  static ThemeData _buildLight() {
    final colorScheme = ColorScheme.fromSeed(seedColor: AppColors.leafGreen)
        .copyWith(
          primary: AppColors.leafGreen,
          tertiary: AppColors.carrot,
          error: AppColors.tomato,
          surface: AppColors.surface,
        );
    const rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );
    const buttonStyle = ButtonStyle(shape: WidgetStatePropertyAll(rounded));
    // Judul dan label M3 memakai w500, yang jatuh ke file Regular; w600
    // membuat file SemiBold benar-benar terpakai.
    const semiBold = TextStyle(fontWeight: FontWeight.w600);

    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.sackCream,
      fontFamily: 'PlusJakartaSans',
      textTheme: const TextTheme(
        titleLarge: semiBold,
        titleMedium: semiBold,
        titleSmall: semiBold,
        labelLarge: semiBold,
        labelMedium: semiBold,
        labelSmall: semiBold,
      ),
      // Krem menyatu dengan latar saat diam; berubah saat isi tergulir ke
      // bawahnya, karena warna tetap menghapus penanda scrolled-under M3.
      appBarTheme: AppBarTheme(
        backgroundColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.scrolledUnder)
              ? colorScheme.surfaceContainer
              : AppColors.sackCream,
        ),
      ),
      cardTheme: const CardThemeData(color: AppColors.surface, shape: rounded),
      filledButtonTheme: const FilledButtonThemeData(style: buttonStyle),
      elevatedButtonTheme: const ElevatedButtonThemeData(style: buttonStyle),
      outlinedButtonTheme: const OutlinedButtonThemeData(style: buttonStyle),
      textButtonTheme: const TextButtonThemeData(style: buttonStyle),
    );
  }
}
