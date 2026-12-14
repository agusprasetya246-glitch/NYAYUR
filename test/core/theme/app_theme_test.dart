import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/theme/app_colors.dart';
import 'package:nyayur/core/theme/app_theme.dart';

void main() {
  final theme = AppTheme.light;

  test('warna sesuai ARCHITECTURE 3.1', () {
    expect(theme.colorScheme.primary, AppColors.leafGreen);
    expect(theme.colorScheme.tertiary, AppColors.carrot);
    expect(theme.colorScheme.error, AppColors.tomato);
    expect(theme.colorScheme.surface, AppColors.surface);
    expect(theme.scaffoldBackgroundColor, AppColors.sackCream);
  });

  test('AppBar krem saat diam, surfaceContainer saat isi tergulir', () {
    final background = theme.appBarTheme.backgroundColor;

    expect(
      WidgetStateProperty.resolveAs(background, <WidgetState>{}),
      AppColors.sackCream,
    );
    expect(
      WidgetStateProperty.resolveAs(background, {WidgetState.scrolledUnder}),
      theme.colorScheme.surfaceContainer,
    );
  });

  test('judul dan label memakai Plus Jakarta Sans SemiBold', () {
    final titleLarge = theme.textTheme.titleLarge!;
    final labelLarge = theme.textTheme.labelLarge!;

    expect(titleLarge.fontFamily, 'PlusJakartaSans');
    expect(titleLarge.fontWeight, FontWeight.w600);
    expect(labelLarge.fontWeight, FontWeight.w600);
    expect(theme.textTheme.bodyMedium!.fontFamily, 'PlusJakartaSans');
  });
}
