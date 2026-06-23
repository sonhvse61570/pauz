import 'package:flutter/material.dart';

/// Color-less typography scale from the design mockup. Widgets apply color
/// from the active theme (`ColorScheme.onSurface` / `context.tokens.secondaryText`).
abstract class AppText {
  static const screenTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
  );
  static const greetingTitle = TextStyle(
    fontSize: 23,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.23,
  );
  static const statValue = TextStyle(
    fontSize: 25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );
  static const taskHero = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
  static const nextStepHero = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );
  static const sectionLabel = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.25,
  );
  static const cardTitle = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
  static const fieldLabel = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(fontSize: 14, height: 1.45);
}
