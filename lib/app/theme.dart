import 'package:flutter/material.dart';

const double kCardRadius = 12.0;
const double kButtonRadius = 8.0;

abstract class AppColors {
  static const primary = Color(0xFF534AB7);
  static const success = Color(0xFF1D9E75);
  static const bgLight = Color(0xFFFFFFFF);
  static const bgDark = Color(0xFF0F0F12);
  static const cardLight = Color(0xFFF6F6F4);
  static const cardDark = Color(0xFF18181C);
  static const textPrimaryLight = Color(0xFF1A1A1A);
  static const textPrimaryDark = Color(0xFFF0EFEB);
  static const textSecondary = Color(0xFF88877F);
}

ThemeData _base(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: brightness,
      ).copyWith(
        primary: AppColors.primary,
        secondary: AppColors.success,
        surface: isDark ? AppColors.cardDark : AppColors.cardLight,
      );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
    cardTheme: CardThemeData(
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kButtonRadius),
        ),
      ),
    ),
  );
}

final ThemeData lightTheme = _base(Brightness.light);
final ThemeData darkTheme = _base(Brightness.dark);
