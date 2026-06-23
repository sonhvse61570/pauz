import 'package:flutter/material.dart';
import 'theme.dart';

/// Semantic design tokens not expressible via [ColorScheme]. Resolved per
/// brightness and read in widgets through `context.tokens`.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.cardBorder,
    required this.tintSuccessBg,
    required this.tintSuccessBorder,
    required this.tintPrimaryBg,
    required this.tintPrimaryBorder,
    required this.nextAccent,
    required this.secondaryText,
    required this.ctaShadow,
  });

  final Color cardBorder;
  final Color tintSuccessBg;
  final Color tintSuccessBorder;
  final Color tintPrimaryBg;
  final Color tintPrimaryBorder;
  final Color nextAccent;
  final Color secondaryText;
  final List<BoxShadow> ctaShadow;

  static const List<BoxShadow> _ctaShadow = [
    BoxShadow(
      color: Color(0xB3534AB7), // primary @ 0.7
      blurRadius: 26,
      spreadRadius: -8,
      offset: Offset(0, 10),
    ),
  ];

  static const light = AppTokens(
    cardBorder: Color(0x0F000000), // rgba(0,0,0,0.06)
    tintSuccessBg: Color(0x1A1D9E75), // success @ 0.10
    tintSuccessBorder: Color(0x591D9E75), // success @ 0.35
    tintPrimaryBg: Color(0x1A534AB7), // primary @ 0.10
    tintPrimaryBorder: Color(0x40534AB7), // primary @ 0.25
    nextAccent: AppColors.primary,
    secondaryText: AppColors.textSecondary,
    ctaShadow: _ctaShadow,
  );

  static const dark = AppTokens(
    cardBorder: Color(0x12FFFFFF), // rgba(255,255,255,0.07)
    tintSuccessBg: Color(0x1A1D9E75),
    tintSuccessBorder: Color(0x591D9E75),
    tintPrimaryBg: Color(0x1A534AB7),
    tintPrimaryBorder: Color(0x40534AB7),
    nextAccent: Color(0xFF7B73D6),
    secondaryText: AppColors.textSecondary,
    ctaShadow: _ctaShadow,
  );

  @override
  AppTokens copyWith({
    Color? cardBorder,
    Color? tintSuccessBg,
    Color? tintSuccessBorder,
    Color? tintPrimaryBg,
    Color? tintPrimaryBorder,
    Color? nextAccent,
    Color? secondaryText,
    List<BoxShadow>? ctaShadow,
  }) => AppTokens(
    cardBorder: cardBorder ?? this.cardBorder,
    tintSuccessBg: tintSuccessBg ?? this.tintSuccessBg,
    tintSuccessBorder: tintSuccessBorder ?? this.tintSuccessBorder,
    tintPrimaryBg: tintPrimaryBg ?? this.tintPrimaryBg,
    tintPrimaryBorder: tintPrimaryBorder ?? this.tintPrimaryBorder,
    nextAccent: nextAccent ?? this.nextAccent,
    secondaryText: secondaryText ?? this.secondaryText,
    ctaShadow: ctaShadow ?? this.ctaShadow,
  );

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      tintSuccessBg: Color.lerp(tintSuccessBg, other.tintSuccessBg, t)!,
      tintSuccessBorder: Color.lerp(
        tintSuccessBorder,
        other.tintSuccessBorder,
        t,
      )!,
      tintPrimaryBg: Color.lerp(tintPrimaryBg, other.tintPrimaryBg, t)!,
      tintPrimaryBorder: Color.lerp(
        tintPrimaryBorder,
        other.tintPrimaryBorder,
        t,
      )!,
      nextAccent: Color.lerp(nextAccent, other.nextAccent, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      ctaShadow: t < 0.5 ? ctaShadow : other.ctaShadow,
    );
  }
}

extension AppTokensX on BuildContext {
  AppTokens get tokens =>
      Theme.of(this).extension<AppTokens>() ?? AppTokens.dark;
}
