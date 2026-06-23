# Task 2 Report: PrimaryCta Widget (Phase 8 Core UI Refresh)

## Status
COMPLETE — TDD RED/GREEN cycle done, format clean, analyze clean, committed.

## TDD Cycle

### RED (Step 2)
Command: `flutter test test/shared/widgets/primary_cta_test.dart`
Output:
```
test/shared/widgets/primary_cta_test.dart:5:8: Error: Error when reading
  'lib/shared/widgets/primary_cta.dart': No such file or directory
00:00 +0 -1: Some tests failed.
```
Expected failure confirmed — `primary_cta.dart` did not exist.

### GREEN (Step 4)
Command: `flutter test test/shared/widgets/primary_cta_test.dart`
Output:
```
00:00 +1: All tests passed!
```
Test: `PrimaryCta shows label/icon and fires onPressed` — label visible, icon visible, tap fires callback.

## Format & Analyze
- `dart format lib/shared/widgets/primary_cta.dart test/shared/widgets/primary_cta_test.dart`
  — test file reformatted (trailing-comma style); widget file already clean.
- `flutter analyze --fatal-infos`: `No issues found! (ran in 4.5s)`

## Files Changed
- `lib/shared/widgets/primary_cta.dart` (created) — 56px tall, radius-16, primary fill, `context.tokens.ctaShadow` when enabled.
- `test/shared/widgets/primary_cta_test.dart` (created) — verbatim from brief, reformatted by `dart format`.

## Commit
`e9fbf74 feat(ui): add PrimaryCta widget`
Branch: `feature/phase8-core-ui-refresh`

## Self-Review

### Correctness
- Height: `minimumSize: const Size.fromHeight(56)` — meets 56px requirement.
- Radius: `BorderRadius.circular(16)` applied to both `DecoratedBox` and button `shape` — consistent rounding with no clipping mismatch.
- Shadow: `context.tokens.ctaShadow` used when `enabled` (onPressed != null), empty list when disabled — correct gating per spec.
- Color: `AppColors.primary` fill, `Colors.white` foreground — matches brief and mockup.

### Interface compliance
- Constructor: `({Key? key, required String label, IconData? icon, required VoidCallback? onPressed})` — matches brief exactly.
- Imports: relative paths `../../app/theme.dart` and `../../app/tokens.dart` — correct.

### Edge cases handled
- `icon == null` renders `SizedBox.shrink()` to avoid null assertion on `FilledButton.icon`'s icon slot; widget still works label-only.
- `onPressed == null` disables the button and removes the glow shadow.

## Concerns
None blocking. One minor note: using `SizedBox.shrink()` as the icon placeholder when `icon == null` is slightly unconventional; an alternative would be switching to `FilledButton` (non-`.icon`) when no icon is provided. However, the brief explicitly uses `FilledButton.icon` and the approach renders without visual artefact and passes tests cleanly.

---

## Review-Findings Fix (2026-06-23)

### Finding 1 (Important) — Phantom gap on no-icon path

**Root cause:** `FilledButton.icon` injects a fixed ~8px gap between the icon slot and the label regardless of the icon widget's size. Passing `SizedBox.shrink()` as the icon still triggers that gap, causing the label to be off-center when no icon is provided.

**Fix applied in `lib/shared/widgets/primary_cta.dart`:**
- Extracted a shared `final style = FilledButton.styleFrom(...)` local variable (56px height, `AppColors.primary` fill, white foreground, 17/w600 text, radius-16 shape).
- Branched widget type: when `icon != null` → `FilledButton.icon(icon: Icon(icon, size: 20), label: Text(label), style: style)`; when `icon == null` → `FilledButton(child: Text(label), style: style)`.
- Both branches share the extracted `style` — no duplication.
- `DecoratedBox` wrapper with `ctaShadow` gating unchanged.

### Finding 2 (Minor) — Test coverage

**Added to `test/shared/widgets/primary_cta_test.dart`:**
- `'PrimaryCta no-icon path renders label with no Icon widget'` — pumps `PrimaryCta(label: 'Save', onPressed: () {})`, asserts label visible and `find.byType(Icon)` finds nothing.
- `'PrimaryCta disabled path has null onPressed'` — pumps `PrimaryCta(label: 'Save', onPressed: null)`, asserts the underlying `FilledButton.onPressed` is null.

### Verification

```
$ dart format lib/shared/widgets/primary_cta.dart test/shared/widgets/primary_cta_test.dart
Formatted 2 files (2 changed) in 0.01 seconds.

$ flutter analyze --fatal-infos lib/shared/widgets/primary_cta.dart test/shared/widgets/primary_cta_test.dart
Analyzing 2 items...
No issues found! (ran in 1.3s)

$ flutter test test/shared/widgets/primary_cta_test.dart --reporter expanded
00:00 +0: PrimaryCta shows label/icon and fires onPressed
00:00 +1: PrimaryCta no-icon path renders label with no Icon widget
00:00 +2: PrimaryCta disabled path has null onPressed
00:00 +3: All tests passed!
```

3/3 tests passed.
