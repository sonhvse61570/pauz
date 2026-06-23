# Phase 8 — Core UI Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refine the five core screens (Home, Create, Confirm, Resume, Auth) to the Claude Design mockup's fidelity in both dark and light themes, by extracting a shared design layer (typography + semantic-color tokens + a few reusable widgets) and restyling each screen — no logic or data changes.

**Architecture:** Extend the already-centralized `lib/app/theme.dart`. Add an `AppTokens` `ThemeExtension` for semantic colors not in `ColorScheme` (card border, tint boxes, "Next ·" accent, CTA shadow) and an `AppText` set of color-less typography constants. Screens read everything via `Theme.of(context)` / `context.tokens`, so dark/light branch automatically. Three new shared widgets (`PrimaryCta`, `SectionHeader`, `TintBox`) absorb the repeating mockup patterns; existing `StatCard`/`SnapshotCard` are refined.

**Tech Stack:** Flutter (Material 3), Riverpod, go_router, `intl`/ARB localization (7 locales), `flutter_test`.

## Global Constraints

- **No new l10n keys** — every visible string already exists in the 7 ARB files (`homeSeeAll`, `createTitle`, etc. verified present). Do NOT hardcode user-visible text; always use `AppLocalizations.of(context)` (`t`).
- **Preserve i18n & RTL** — use `EdgeInsetsDirectional` / `AlignmentDirectional` for asymmetric insets; never `EdgeInsets.only(left:/right:)`. Hebrew (`he`) must stay correct.
- **No logic/behavior change** — providers, routes, sync, the 30s timer, and these widget keys are untouched: `field_task`, `field_progress`, `field_next`, `link_url_<i>`, `link_label_<i>`, `remove_link_<i>`, `add_link`, `save_snapshot`, `edit_snapshot`, `link_<url>`, `auth_google`.
- **Both themes, equal fidelity** — no color hardcoded to one brightness; resolve via `ColorScheme` or `AppTokens`.
- **Keep existing tests green** — `test/features/auth_screen_test.dart`, `test/features/snapshot_form_test.dart`.
- **Gates per task** — `dart format .` and `flutter analyze --fatal-infos` must be clean before each commit.
- **Tokens to reuse verbatim:** primary `#534AB7`, primaryDark `#8A82E6`, success `#1D9E75`, card border dark `rgba(255,255,255,0.07)` / light `rgba(0,0,0,0.06)`, next-accent dark `#7B73D6`, CTA shadow `0 10px 26px -8px rgba(83,74,183,0.7)`, secondary text `#88877F`, radii: card 12/14, button 8, CTA 16.

---

### Task 1: Design tokens — `AppTokens` extension, `AppText` typography, `context.tokens`

**Files:**
- Create: `lib/app/tokens.dart`
- Create: `lib/app/text_styles.dart`
- Modify: `lib/app/theme.dart` (register extension on both themes)
- Test: `test/app/tokens_test.dart`

**Interfaces:**
- Produces: `class AppTokens extends ThemeExtension<AppTokens>` with fields `Color cardBorder, tintSuccessBg, tintSuccessBorder, tintPrimaryBg, tintPrimaryBorder, nextAccent, secondaryText` and `List<BoxShadow> ctaShadow`; static `AppTokens.light` / `AppTokens.dark`.
- Produces: `extension AppTokensX on BuildContext { AppTokens get tokens; }`
- Produces: `abstract class AppText` with static `const TextStyle` constants: `greetingTitle, statValue, taskHero, sectionLabel, cardTitle, fieldLabel, body, nextStepHero, screenTitle`.

- [ ] **Step 1: Write the failing test**

```dart
// test/app/tokens_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/app/tokens.dart';
import 'package:pauz/app/text_styles.dart';

void main() {
  testWidgets('AppTokens resolves per brightness via context.tokens', (tester) async {
    late AppTokens darkTok;
    late AppTokens lightTok;
    await tester.pumpWidget(MaterialApp(
      theme: lightTheme,
      home: Builder(builder: (c) { lightTok = c.tokens; return const SizedBox(); }),
    ));
    await tester.pumpWidget(MaterialApp(
      theme: darkTheme,
      home: Builder(builder: (c) { darkTok = c.tokens; return const SizedBox(); }),
    ));
    expect(darkTok.nextAccent, const Color(0xFF7B73D6));
    expect(lightTok.nextAccent, AppColors.primary);
    expect(darkTok.secondaryText, AppColors.textSecondary);
    expect(darkTok.ctaShadow, isNotEmpty);
  });

  test('AppText exposes the mockup type scale', () {
    expect(AppText.statValue.fontSize, 25);
    expect(AppText.statValue.fontWeight, FontWeight.w700);
    expect(AppText.taskHero.fontSize, 28);
    expect(AppText.sectionLabel.fontWeight, FontWeight.w600);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/app/tokens_test.dart`
Expected: FAIL — `tokens.dart`/`text_styles.dart` don't exist (compile error).

- [ ] **Step 3: Create `lib/app/text_styles.dart`**

```dart
import 'package:flutter/material.dart';

/// Color-less typography scale from the design mockup. Widgets apply color
/// from the active theme (`ColorScheme.onSurface` / `context.tokens.secondaryText`).
abstract class AppText {
  static const screenTitle = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
  static const greetingTitle =
      TextStyle(fontSize: 23, fontWeight: FontWeight.w700, letterSpacing: -0.23);
  static const statValue =
      TextStyle(fontSize: 25, fontWeight: FontWeight.w700, letterSpacing: -0.5);
  static const taskHero =
      TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.2);
  static const nextStepHero =
      TextStyle(fontSize: 20, fontWeight: FontWeight.w600, height: 1.4);
  static const sectionLabel =
      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 1.25);
  static const cardTitle = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
  static const fieldLabel = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
  static const body = TextStyle(fontSize: 14, height: 1.45);
}
```

- [ ] **Step 4: Create `lib/app/tokens.dart`**

```dart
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
      tintSuccessBorder: Color.lerp(tintSuccessBorder, other.tintSuccessBorder, t)!,
      tintPrimaryBg: Color.lerp(tintPrimaryBg, other.tintPrimaryBg, t)!,
      tintPrimaryBorder: Color.lerp(tintPrimaryBorder, other.tintPrimaryBorder, t)!,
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
```

- [ ] **Step 5: Register the extension in `lib/app/theme.dart`**

In `_base`, add `extensions` to the returned `ThemeData(...)` (right after `navigationBarTheme: ...,`):

```dart
    extensions: <ThemeExtension<dynamic>>[
      isDark ? AppTokens.dark : AppTokens.light,
    ],
```

Add the import at the top of `theme.dart`:

```dart
import 'tokens.dart';
```

- [ ] **Step 6: Run tests to verify they pass**

Run: `flutter test test/app/tokens_test.dart`
Expected: PASS (both tests).

- [ ] **Step 7: Format, analyze, commit**

```bash
dart format lib/app/tokens.dart lib/app/text_styles.dart lib/app/theme.dart test/app/tokens_test.dart
flutter analyze --fatal-infos
git add lib/app/tokens.dart lib/app/text_styles.dart lib/app/theme.dart test/app/tokens_test.dart
git commit -m "feat(theme): add AppTokens extension and AppText type scale"
```

---

### Task 2: `PrimaryCta` widget

**Files:**
- Create: `lib/shared/widgets/primary_cta.dart`
- Test: `test/shared/widgets/primary_cta_test.dart`

**Interfaces:**
- Consumes: `context.tokens` (Task 1).
- Produces: `class PrimaryCta extends StatelessWidget` with `({Key? key, required String label, IconData? icon, required VoidCallback? onPressed})`. 56px tall, radius-16, primary fill, `tokens.ctaShadow` when enabled.

- [ ] **Step 1: Write the failing test**

```dart
// test/shared/widgets/primary_cta_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/shared/widgets/primary_cta.dart';

void main() {
  testWidgets('PrimaryCta shows label/icon and fires onPressed', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      theme: darkTheme,
      home: Scaffold(
        body: PrimaryCta(
          label: 'Snapshot now',
          icon: Icons.pause,
          onPressed: () => tapped = true,
        ),
      ),
    ));
    expect(find.text('Snapshot now'), findsOneWidget);
    expect(find.byIcon(Icons.pause), findsOneWidget);
    await tester.tap(find.byType(PrimaryCta));
    expect(tapped, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/shared/widgets/primary_cta_test.dart`
Expected: FAIL — `primary_cta.dart` missing.

- [ ] **Step 3: Create `lib/shared/widgets/primary_cta.dart`**

```dart
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';

/// The mockup's large primary call-to-action: 56px tall, 16px radius, primary
/// fill, soft purple glow. Used for "Snapshot now" and "Save".
class PrimaryCta extends StatelessWidget {
  const PrimaryCta({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: enabled ? context.tokens.ctaShadow : const [],
      ),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 20),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/shared/widgets/primary_cta_test.dart`
Expected: PASS.

- [ ] **Step 5: Format, analyze, commit**

```bash
dart format lib/shared/widgets/primary_cta.dart test/shared/widgets/primary_cta_test.dart
flutter analyze --fatal-infos
git add lib/shared/widgets/primary_cta.dart test/shared/widgets/primary_cta_test.dart
git commit -m "feat(ui): add PrimaryCta widget"
```

---

### Task 3: `SectionHeader` widget

**Files:**
- Create: `lib/shared/widgets/section_header.dart`
- Test: `test/shared/widgets/section_header_test.dart`

**Interfaces:**
- Consumes: `AppText.sectionLabel`, `context.tokens.secondaryText`.
- Produces: `class SectionHeader extends StatelessWidget` with `({Key? key, required String label, String? actionLabel, VoidCallback? onAction})`. Renders the label UPPERCASED in `sectionLabel` style; optional trailing tappable action text in the primary accent.

- [ ] **Step 1: Write the failing test**

```dart
// test/shared/widgets/section_header_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/shared/widgets/section_header.dart';

void main() {
  testWidgets('SectionHeader uppercases label and fires action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      theme: darkTheme,
      home: Scaffold(
        body: SectionHeader(
          label: 'Recent',
          actionLabel: 'See all',
          onAction: () => tapped = true,
        ),
      ),
    ));
    expect(find.text('RECENT'), findsOneWidget);
    await tester.tap(find.text('See all'));
    expect(tapped, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/shared/widgets/section_header_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Create `lib/shared/widgets/section_header.dart`**

```dart
import 'package:flutter/material.dart';
import '../../app/text_styles.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';

/// Uppercase section label with an optional trailing action link (e.g. "See all").
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.label,
    this.actionLabel,
    this.onAction,
  });

  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label.toUpperCase(),
          style: AppText.sectionLabel.copyWith(color: context.tokens.secondaryText),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionLabel!,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ),
      ],
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/shared/widgets/section_header_test.dart`
Expected: PASS.

- [ ] **Step 5: Format, analyze, commit**

```bash
dart format lib/shared/widgets/section_header.dart test/shared/widgets/section_header_test.dart
flutter analyze --fatal-infos
git add lib/shared/widgets/section_header.dart test/shared/widgets/section_header_test.dart
git commit -m "feat(ui): add SectionHeader widget"
```

---

### Task 4: `TintBox` widget

**Files:**
- Create: `lib/shared/widgets/tint_box.dart`
- Test: `test/shared/widgets/tint_box_test.dart`

**Interfaces:**
- Consumes: `context.tokens` tint fields.
- Produces: `class TintBox extends StatelessWidget` with `({Key? key, required Widget child, TintVariant variant = TintVariant.primary, EdgeInsetsGeometry padding = const EdgeInsets.all(18)})` and `enum TintVariant { primary, success }`. Renders a rounded (12px) container with the variant's bg + 0.5px border from tokens.

- [ ] **Step 1: Write the failing test**

```dart
// test/shared/widgets/tint_box_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/shared/widgets/tint_box.dart';

void main() {
  testWidgets('TintBox renders its child', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: darkTheme,
      home: const Scaffold(
        body: TintBox(variant: TintVariant.success, child: Text('hi')),
      ),
    ));
    expect(find.text('hi'), findsOneWidget);
    expect(find.byType(TintBox), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/shared/widgets/tint_box_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Create `lib/shared/widgets/tint_box.dart`**

```dart
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';

enum TintVariant { primary, success }

/// Soft tinted container used for the confirm widget-hint and the resume
/// next-step hero. Background + 0.5px border come from [AppTokens].
class TintBox extends StatelessWidget {
  const TintBox({
    super.key,
    required this.child,
    this.variant = TintVariant.primary,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final TintVariant variant;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens;
    final isSuccess = variant == TintVariant.success;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isSuccess ? tok.tintSuccessBg : tok.tintPrimaryBg,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(
          width: 0.5,
          color: isSuccess ? tok.tintSuccessBorder : tok.tintPrimaryBorder,
        ),
      ),
      child: child,
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/shared/widgets/tint_box_test.dart`
Expected: PASS.

- [ ] **Step 5: Format, analyze, commit**

```bash
dart format lib/shared/widgets/tint_box.dart test/shared/widgets/tint_box_test.dart
flutter analyze --fatal-infos
git add lib/shared/widgets/tint_box.dart test/shared/widgets/tint_box_test.dart
git commit -m "feat(ui): add TintBox widget"
```

---

### Task 5: Refine `StatCard` and `SnapshotCard`

**Files:**
- Modify: `lib/shared/widgets/stat_card.dart`
- Modify: `lib/shared/widgets/snapshot_card.dart`
- Test: `test/shared/widgets/stat_card_test.dart`

**Interfaces:**
- Consumes: `AppText`, `context.tokens` (cardBorder, secondaryText, nextAccent).
- StatCard/SnapshotCard public constructors UNCHANGED (drop-in).

- [ ] **Step 1: Write the failing test**

```dart
// test/shared/widgets/stat_card_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/shared/widgets/stat_card.dart';

void main() {
  testWidgets('StatCard shows label and value', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: darkTheme,
      home: const Scaffold(
        body: Row(children: [StatCard(label: 'Focus today', value: '3h 42m')]),
      ),
    ));
    expect(find.text('Focus today'), findsOneWidget);
    expect(find.text('3h 42m'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails (or passes trivially)**

Run: `flutter test test/shared/widgets/stat_card_test.dart`
Expected: PASS already (StatCard renders these). This test is a regression guard — keep it.

- [ ] **Step 3: Replace `lib/shared/widgets/stat_card.dart` body**

```dart
import 'package:flutter/material.dart';
import '../../app/text_styles.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.accent,
  });
  final String label;
  final String value;
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tok = context.tokens;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(width: 0.5, color: tok.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: tok.secondaryText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppText.statValue.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
            ),
            if (accent != null) ...[
              const SizedBox(height: 6),
              Text(
                accent!,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Replace `lib/shared/widgets/snapshot_card.dart` body**

```dart
import 'package:flutter/material.dart';
import '../../app/text_styles.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../data/local/database.dart';
import '../../l10n/app_localizations.dart';

class SnapshotCard extends StatelessWidget {
  const SnapshotCard({
    super.key,
    required this.snapshot,
    this.onTap,
    this.trailing,
  });
  final Snapshot snapshot;
  final VoidCallback? onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tok = context.tokens;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(width: 0.5, color: tok.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      snapshot.task,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.cardTitle.copyWith(color: textPrimary),
                    ),
                  ),
                  if (trailing != null)
                    Text(
                      trailing!,
                      style: TextStyle(fontSize: 12, color: tok.secondaryText),
                    ),
                ],
              ),
              if ((snapshot.nextStep ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      AppLocalizations.of(context).cardNextPrefix,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tok.nextAccent,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        snapshot.nextStep!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: tok.secondaryText),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
```

> Note: `SnapshotCard` now carries its own `margin` (10px). In Task 6 the Home list no longer wraps each card in extra spacing.

- [ ] **Step 5: Run tests to verify they pass**

Run: `flutter test test/shared/widgets/stat_card_test.dart`
Expected: PASS.

- [ ] **Step 6: Format, analyze, commit**

```bash
dart format lib/shared/widgets/stat_card.dart lib/shared/widgets/snapshot_card.dart test/shared/widgets/stat_card_test.dart
flutter analyze --fatal-infos
git add lib/shared/widgets/stat_card.dart lib/shared/widgets/snapshot_card.dart test/shared/widgets/stat_card_test.dart
git commit -m "refactor(ui): refine StatCard/SnapshotCard to design tokens"
```

---

### Task 6: Home screen restyle

**Files:**
- Modify: `lib/features/home/home_screen.dart`
- Test: `test/features/home_screen_test.dart`

**Interfaces:**
- Consumes: `PrimaryCta` (Task 2), `SectionHeader` (Task 3), refined `StatCard`/`SnapshotCard` (Task 5), `AppText`, `context.tokens`.
- The avatar shows the first letter of `full_name`, or `?` when anonymous.

- [ ] **Step 1: Write the failing test**

```dart
// test/features/home_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/home/home_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  testWidgets('Home shows greeting and Snapshot now CTA', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        recentSnapshotsProvider.overrideWith((ref) => Stream.value(<Snapshot>[])),
      ],
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HomeScreen(),
      ),
    ));
    await tester.pump();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Snapshot now'), findsOneWidget);
  });
}
```

> If `recentSnapshotsProvider` is not a `StreamProvider`, adjust the override to match its type (check `lib/providers/providers.dart`); the assertion stays the same. Also add an `authStateProvider` override if the screen throws from uninitialized Supabase in the test harness (the screen only reads `.value?.userMetadata`, so a stream/value yielding `null` is sufficient).

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/home_screen_test.dart`
Expected: FAIL — the CTA currently renders via `FilledButton.icon`; after the override compiles it should find the text, but run first to confirm the harness/overrides compile. If it already passes, proceed (it becomes a regression guard).

- [ ] **Step 3: Replace `home_screen.dart` `build` body**

Replace the file's imports block to add the new widgets and tokens, and rewrite the `ListView` children. Full new file:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/text_styles.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/extensions/datetime_ext.dart';
import '../../shared/widgets/primary_cta.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/snapshot_card.dart';
import '../../shared/widgets/stat_card.dart';
import '../stats/today_stats.dart';
import 'greeting.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final tok = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final recent = ref.watch(recentSnapshotsProvider);
    final now = DateTime.now();
    final name =
        ref.watch(authStateProvider).value?.userMetadata?['full_name'] as String?;
    final greeting = greetingText(
      hour: now.hour,
      morning: t.homeGreetingMorning,
      afternoon: t.homeGreetingAfternoon,
      evening: t.homeGreetingEvening,
      name: name,
    );
    final initial = (name == null || name.trim().isEmpty)
        ? '?'
        : name.trim().characters.first.toUpperCase();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting,
                        style: AppText.greetingTitle.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat.MMMMEEEEd().format(now),
                        style: TextStyle(fontSize: 14, color: tok.secondaryText),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    border: Border.all(width: 0.5, color: tok.cardBorder),
                  ),
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: tok.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            recent.maybeWhen(
              data: (list) {
                final today = snapshotsOn(list, now);
                final stats = TodayStats.compute(today);
                return Row(
                  children: [
                    StatCard(label: t.homeFocusToday, value: focusLabel(stats.focusTime)),
                    const SizedBox(width: 12),
                    StatCard(label: t.homeInterrupted, value: '${stats.interruptCount}×'),
                  ],
                );
              },
              orElse: () => const SizedBox(height: 92),
            ),
            const SizedBox(height: 18),
            PrimaryCta(
              label: t.homeSnapshotNow,
              icon: Icons.pause,
              onPressed: () => context.push('/snapshot/create'),
            ),
            const SizedBox(height: 22),
            SectionHeader(
              label: t.homeRecent,
              actionLabel: t.homeSeeAll,
              onAction: () => context.go('/timeline'),
            ),
            const SizedBox(height: 12),
            recent.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (_, _) => Text(t.homeEmpty),
              data: (list) => list.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(t.homeEmpty, textAlign: TextAlign.center),
                    )
                  : Column(
                      children: [
                        for (final s in list)
                          SnapshotCard(
                            snapshot: s,
                            trailing: relativeTime(
                              t,
                              s.createdAt,
                              nowMillis: now.millisecondsSinceEpoch,
                            ),
                            onTap: () => context.push('/snapshot/${s.id}'),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
```

> `characters.first` requires the `characters` package, already a transitive Flutter dep; if analyze flags the import, add `import 'package:characters/characters.dart';`.

- [ ] **Step 4: Run test + full suite**

Run: `flutter test test/features/home_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Format, analyze, commit**

```bash
dart format lib/features/home/home_screen.dart test/features/home_screen_test.dart
flutter analyze --fatal-infos
git add lib/features/home/home_screen.dart test/features/home_screen_test.dart
git commit -m "feat(home): restyle to design mockup (avatar, CTA, section header)"
```

---

### Task 7: Create screen + form restyle

**Files:**
- Modify: `lib/features/snapshot/snapshot_create_screen.dart` (countdown chip styling only)
- Modify: `lib/features/snapshot/widgets/snapshot_form.dart` (field labels via `AppText`, `PrimaryCta` save)
- Test: `test/features/snapshot_form_test.dart` (existing — must stay green)

**Interfaces:**
- Consumes: `PrimaryCta`, `AppText`.
- Keys unchanged: `field_task`, `field_progress`, `field_next`, `link_url_<i>`, `link_label_<i>`, `remove_link_<i>`, `add_link`, `save_snapshot`.

- [ ] **Step 1: Run the existing form test to capture the green baseline**

Run: `flutter test test/features/snapshot_form_test.dart`
Expected: PASS (baseline before changes).

- [ ] **Step 2: Update `_Label` in `snapshot_form.dart`**

Replace the `_Label` class at the bottom of the file:

```dart
class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: AppText.fieldLabel),
  );
}
```

Add at the top of `snapshot_form.dart`:

```dart
import '../../../app/text_styles.dart';
import '../../../shared/widgets/primary_cta.dart';
```

- [ ] **Step 3: Swap the save button to `PrimaryCta`**

In `snapshot_form.dart` `build`, replace the trailing `FilledButton(... key: save_snapshot ...)` with:

```dart
        PrimaryCta(
          key: const Key('save_snapshot'),
          label: widget.saveLabel ?? t.createSave,
          onPressed: _canSave ? _save : null,
        ),
```

- [ ] **Step 4: Style the countdown chip in `snapshot_create_screen.dart`**

Replace the `Chip(...)` in `actions` with a tokenized pill (keeps the same text):

```dart
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timer_outlined, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    '0:${_remaining.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
```

- [ ] **Step 5: Run the form test to verify it still passes**

Run: `flutter test test/features/snapshot_form_test.dart`
Expected: PASS (keys + save-disabled-when-empty behavior preserved).

- [ ] **Step 6: Format, analyze, commit**

```bash
dart format lib/features/snapshot/snapshot_create_screen.dart lib/features/snapshot/widgets/snapshot_form.dart
flutter analyze --fatal-infos
git add lib/features/snapshot/snapshot_create_screen.dart lib/features/snapshot/widgets/snapshot_form.dart
git commit -m "feat(create): restyle countdown chip, field labels, save CTA"
```

---

### Task 8: Confirm screen restyle

**Files:**
- Modify: `lib/features/snapshot/snapshot_confirm_screen.dart`
- Test: `test/features/confirm_screen_test.dart`

**Interfaces:**
- Consumes: `TintBox` (Task 4), `AppText`, `context.tokens`.

- [ ] **Step 1: Write the failing test**

```dart
// test/features/confirm_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/snapshot_confirm_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  testWidgets('Confirm shows title and Done button', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        snapshotByIdProvider('x').overrideWith((ref) => Stream<Snapshot?>.value(null)),
      ],
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SnapshotConfirmScreen(id: 'x'),
      ),
    ));
    await tester.pump();
    expect(find.byType(SnapshotConfirmScreen), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });
}
```

> Adjust the `snapshotByIdProvider` override to its real type if it isn't a family `StreamProvider` (check `providers.dart`).

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/confirm_screen_test.dart`
Expected: FAIL until override compiles; once compiling, it guards the screen.

- [ ] **Step 3: Replace the widget-hint `Container` with `TintBox`**

In `snapshot_confirm_screen.dart`, add imports:

```dart
import '../../shared/widgets/primary_cta.dart';
import '../../shared/widgets/tint_box.dart';
```

Replace the `Container(margin: const EdgeInsets.only(top: 14) ... )` block with:

```dart
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: TintBox(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline, size: 20, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          t.confirmWidgetHint,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.tokens.secondaryText,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
```

Add `import '../../app/tokens.dart';` for `context.tokens`.

- [ ] **Step 4: Swap the Done button to `PrimaryCta`**

Replace the trailing `FilledButton(onPressed: () => context.go('/'), child: Text(t.confirmDone))` with:

```dart
              PrimaryCta(label: t.confirmDone, onPressed: () => context.go('/')),
```

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/features/confirm_screen_test.dart`
Expected: PASS.

- [ ] **Step 6: Format, analyze, commit**

```bash
dart format lib/features/snapshot/snapshot_confirm_screen.dart test/features/confirm_screen_test.dart
flutter analyze --fatal-infos
git add lib/features/snapshot/snapshot_confirm_screen.dart test/features/confirm_screen_test.dart
git commit -m "feat(confirm): restyle hint box and Done CTA"
```

---

### Task 9: Resume/Detail screen restyle

**Files:**
- Modify: `lib/features/snapshot/snapshot_detail_screen.dart`
- Test: existing suite (no new test; `edit_snapshot`/`link_<url>` keys + Start-working behavior preserved)

**Interfaces:**
- Consumes: `TintBox` (success variant), `AppText.taskHero`, `AppText.nextStepHero`, `context.tokens`.

- [ ] **Step 1: Add imports**

At the top of `snapshot_detail_screen.dart`:

```dart
import '../../app/text_styles.dart';
import '../../app/tokens.dart';
import '../../shared/widgets/tint_box.dart';
```

- [ ] **Step 2: Apply `AppText.taskHero` to the task title**

Replace the task title `Text(s.task, style: const TextStyle(fontSize: 28, ...))` with:

```dart
                      Text(s.task, style: AppText.taskHero),
```

- [ ] **Step 3: Replace the next-step `Container` with a success `TintBox`**

Replace the `Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppColors.success.withValues(...)) ...)` block with:

```dart
                  TintBox(
                    variant: TintVariant.success,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.resumeNextStep.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(s.nextStep!, style: AppText.nextStepHero),
                      ],
                    ),
                  ),
```

- [ ] **Step 4: Tokenize the secondary text colors**

Replace the two remaining `color: AppColors.textSecondary` usages in this file (the "Paused X ago" row and the "where left off" label/body) with `color: context.tokens.secondaryText`. Leave the green "Start working" `FilledButton` (it already overrides `backgroundColor: AppColors.success`) and all keys unchanged.

- [ ] **Step 5: Run the full suite to confirm no regressions**

Run: `flutter test`
Expected: PASS (all existing tests).

- [ ] **Step 6: Format, analyze, commit**

```bash
dart format lib/features/snapshot/snapshot_detail_screen.dart
flutter analyze --fatal-infos
git add lib/features/snapshot/snapshot_detail_screen.dart
git commit -m "feat(resume): restyle task hero and next-step TintBox"
```

---

### Task 10: Auth screen restyle

**Files:**
- Modify: `lib/features/auth/auth_screen.dart`
- Test: `test/features/auth_screen_test.dart` (existing — must stay green)

**Interfaces:**
- Adds a logo mark (the two-bar pause glyph) above the wordmark. Google button keeps key `auth_google`; no Apple button added.

- [ ] **Step 1: Run the existing auth test for the baseline**

Run: `flutter test test/features/auth_screen_test.dart`
Expected: PASS.

- [ ] **Step 2: Insert the logo mark above the wordmark**

In `auth_screen.dart`, replace the first `const Spacer(),` ... `Text('Pauz', ...)` region so the logo mark precedes the wordmark:

```dart
              const Spacer(),
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: context.tokens.ctaShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    _Bar(),
                    SizedBox(width: 6),
                    _Bar(),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Pauz',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
```

Add `import '../../app/tokens.dart';` for `context.tokens`, and add this small private widget at the end of the file:

```dart
class _Bar extends StatelessWidget {
  const _Bar();
  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 28,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
```

- [ ] **Step 3: Run the auth test to verify it still passes**

Run: `flutter test test/features/auth_screen_test.dart`
Expected: PASS (`auth_google` key + sign-in flow unchanged).

- [ ] **Step 4: Format, analyze, commit**

```bash
dart format lib/features/auth/auth_screen.dart
flutter analyze --fatal-infos
git add lib/features/auth/auth_screen.dart
git commit -m "feat(auth): add Pauz logo mark, keep Google sign-in"
```

---

### Task 11: Full verification & manual fidelity pass

**Files:** none (verification only)

- [ ] **Step 1: Format + analyze the whole project**

Run: `dart format --output=none --set-exit-if-changed . && flutter analyze --fatal-infos`
Expected: both clean (CI parity).

- [ ] **Step 2: Run the full test suite**

Run: `flutter test`
Expected: all PASS.

- [ ] **Step 3: Manual fidelity check against the mockup**

Run the app (`flutter run --flavor dev -t lib/main_dev.dart`) and for **each** of Home, Create, Confirm, Resume, Auth:
- Toggle **dark and light** (Settings → Theme) and compare against `design/project/Pauz Screens.dc.html`.
- Switch language to **Hebrew** (Settings → Language) on Home + Create and confirm the layout mirrors correctly (RTL) with no clipped text.
Expected: spacing/hierarchy/colors match the mockup; no overflow; RTL correct.

- [ ] **Step 4: Commit any tweaks from the manual pass**

```bash
git add -A
git commit -m "polish(ui): manual fidelity fixes for phase 8"
```

---

## Out of scope (do not touch this phase)

Timeline / Stats / Settings / Projects layouts (they inherit tokens only), any new metric/data, Apple Sign-In, onboarding, paywall, and the mockup's device chrome (status bar, home indicator, 46px frame).
