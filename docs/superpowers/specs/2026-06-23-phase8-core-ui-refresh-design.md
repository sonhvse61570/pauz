# Phase 8 — Core UI Refresh (Home, Create, Confirm, Resume, Auth)

**Date:** 2026-06-23
**Status:** Approved (design)
**Ships as:** v1.10.0
**Scope:** A UI-only visual refinement of the five core screens to the fidelity of the Claude Design handoff in `design/project/`, in both dark and light themes. Extracts a small shared design layer (typography scale + a `ThemeExtension` + a few reusable widgets). No business logic, no new data/metrics, no backend, no schema migration, no new auth providers.

## Goal

Bring the core capture/resume flow up to a calm/minimal, Linear-like fidelity that matches the mockup, while extracting a reusable design layer so the rest of the app inherits the polish over time. The flow stays functionally identical — only presentation changes.

## Current state (verified in code)

- **Theme already uses the mockup's tokens.** `lib/app/theme.dart` (`AppColors`) already defines `primary #534AB7`, `primaryDark #8A82E6`, `success #1D9E75`, backgrounds `#FFFFFF`/`#0F0F12`, cards `#F6F6F4`/`#18181C`, text `#1A1A1A`/`#F0EFEB`, secondary `#88877F`, and `kCardRadius=12`, `kButtonRadius=8`. Material 3, full light/dark `ThemeData`. So this is **not** a re-theme — it is a layout/typography/component refinement.
- **Typography is scattered.** No named text-style tokens; every screen builds inline `TextStyle(...)` with hardcoded size/weight. This is the main gap.
- **Screens** (all already localized via `AppLocalizations`, all `Consumer*`):
  - Home `lib/features/home/home_screen.dart` — greeting, 2 `StatCard`, "Snapshot now" CTA, recent `SnapshotCard` list.
  - Create `lib/features/snapshot/snapshot_create_screen.dart` + `widgets/snapshot_form.dart` — 30s countdown chip, 3 `TextField`s (keys `field_task`/`field_progress`/`field_next`), link rows, save button.
  - Confirm `lib/features/snapshot/snapshot_confirm_screen.dart` — check icon, read-only recap, info box, Done.
  - Resume/detail `lib/features/snapshot/snapshot_detail_screen.dart` — task title, "where left off", next-step accent box, links, green "Start working".
  - Auth `lib/features/auth/auth_screen.dart` — Pauz heading + tagline + Google button (Apple commented out / deferred).
- **Shared widgets:** `lib/shared/widgets/{stat_card.dart,snapshot_card.dart}` exist and read `Theme.brightness`. Bottom nav is `StatefulShellRoute.indexedStack` themed via `NavigationBarThemeData` in `theme.dart`.
- **i18n:** 7 languages (en, vi, he, es, ko, ja, zh) via ARB files; RTL supported (Hebrew).

## Decisions

### Approach: Material-native theme + minimal shared widgets

Extend the existing centralized theme rather than build a separate design-system package (YAGNI for 5 screens). Screens consume `Theme.of(context)`, so dark/light branch automatically and other screens inherit token/typography upgrades without layout changes this phase.

### 1. Typography scale

Wire a named scale into Material `TextTheme` in `theme.dart`, mapped to the mockup:
- greeting/title `23 / w700 / -0.01em`
- stat value `25 / w700 / -0.02em`
- screen/task hero `28–30 / w700`
- section label `12.5 / w600 / uppercase / +0.1em`
- body `15 / w600` (card title), `13–14` (secondary/body)
- mono caption where the mockup uses it (timestamps) — optional, system mono.

Screens replace inline `TextStyle(...)` with `Theme.of(context).textTheme.*` (or a thin `AppText` accessor). Reduces scatter; both themes resolve via `TextTheme` color.

### 2. Semantic tokens via `ThemeExtension`

Add `AppTokens extends ThemeExtension<AppTokens>` for values not in `ColorScheme`, resolved per brightness:
- `cardBorder` (0.5px, `rgba(255,255,255,0.07)` dark / faint dark light)
- `tintSuccessBg` / `tintSuccessBorder`, `tintPrimaryBg` / `tintPrimaryBorder` (the next-step + hint boxes)
- `nextAccent` (`#7B73D6` dark / `primary` light — the "Next ·" label)
- `ctaShadow` (the purple glow under the primary CTA)
- `secondaryText` (`#88877F`)

### 3. Shared widgets (only the repeating ones)

In `lib/shared/widgets/`:
- `PrimaryCta` — 56px tall, radius-16, optional leading icon, `ctaShadow`. Used by Home "Snapshot now" and Create "Save".
- `SectionHeader` — uppercase label + optional trailing action link ("See all"). Used by Home "Recent".
- `TintBox` — tinted info/hero container (success or primary variant). Used by Confirm widget-hint and Resume next-step hero.
- Refine existing `StatCard` (14px radius, label/value/subtitle hierarchy) and `SnapshotCard` (task row + "Next ·" accent line).

### 4. Per-screen changes (UI only)

- **Home:** greeting + date + avatar circle (initial derived from existing username; no new data) · two stat cards showing existing values (drop the "+18m vs yesterday" delta and "all resumed" — no new metric) · `PrimaryCta` "Snapshot now" · `SectionHeader` "Recent" with "See all" → Timeline tab · `SnapshotCard`s with "Next ·" accent.
- **Create:** "New snapshot" header + 30s countdown chip · 3 fields restyled (labels via typography scale) · tag chips · `PrimaryCta` save. Link rows retained, restyled to match.
- **Confirm:** green check · read-only 3-field recap · widget-hint `TintBox` · "Done" CTA.
- **Resume/detail:** large task title · muted "where you left off" · **next-step hero** in success `TintBox` as the most-emphasized element · "Paused X ago" timestamp · links · green "Start working" CTA.
- **Auth:** Pauz logo mark (two-bar pause glyph) + wordmark + tagline · restyle existing Google button. **No Apple Sign-In** added (deferred; needs Apple account + entitlement work — out of a UI-only phase).

## Architecture / files

- `lib/app/theme.dart` — add `TextTheme` scale + `AppTokens` `ThemeExtension` (registered on both `lightTheme`/`darkTheme`); keep existing `AppColors`.
- `lib/shared/widgets/` — add `primary_cta.dart`, `section_header.dart`, `tint_box.dart`; refine `stat_card.dart`, `snapshot_card.dart`.
- Restyle the 5 screen files listed above; behavior, providers, routes, and widget keys unchanged.
- `lib/l10n/app_en.arb` (+ 6 translations) — add any genuinely new visible strings (e.g. `homeSeeAll`, `createHeader` if absent). All new keys translated in all 7 ARBs; run `flutter gen-l10n`.

## Constraints

- **i18n:** no hardcoded user-visible strings; every new label added to all 7 ARB files.
- **RTL:** use logical insets/alignment (`EdgeInsetsDirectional`, `Directionality`-safe widgets); verify Hebrew layout is not broken.
- **No logic change:** providers, routing, sync, timer behavior untouched; preserve widget keys (`field_task`, `field_progress`, `field_next`) and existing widget tests.
- **Both themes** at equal fidelity; nothing hardcoded to one brightness — all colors via `ColorScheme`/`AppTokens`.

## Testing

- Existing widget tests pass unchanged (keys + behavior preserved).
- `flutter analyze --fatal-infos` and `dart format` clean.
- Manual verification: run the app and compare each of the 5 screens against the mockup in **both** dark and light; spot-check Hebrew (RTL).
- Optional: add golden tests for the 5 screens (both themes) if low-friction; otherwise screenshot verification.

## Out of scope

- Timeline, Stats, Settings, Projects screen layouts (they inherit shared tokens/widgets only).
- Any new data or metrics (focus-delta, resumed-count, etc.).
- Apple Sign-In / new auth providers.
- Onboarding redesign, paywall/monetization.
- Device chrome from the mockup (status bar, home indicator, 46px frame) — that is mockup presentation, not app UI.

## Branch & release

Branch `feature/phase8-core-ui-refresh` → PR to `develop`. Ships as **v1.10.0**.
