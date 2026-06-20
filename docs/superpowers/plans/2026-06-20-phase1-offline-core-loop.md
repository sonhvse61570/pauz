# Phase 1 — Offline Core Loop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build Pauz's offline create → view → resume snapshot loop (5 screens) on a Drift + Riverpod + go_router foundation, with no auth and no network.

**Architecture:** Drift (SQLite) is the single reactive source of truth; screens watch Drift streams through Riverpod providers; a single `SnapshotRepository` writes locally and enqueues an inert `SyncQueue` row per mutation (the stable seam Phase 2 plugs sync into). Pure functions (serialization, `TodayStats`, date grouping) live outside providers for TDD. Light + dark themes follow the OS setting; all strings come from ARB (`en` + `vi`).

**Tech Stack:** Flutter 3.44.2 (via fvm), Dart SDK ^3.12, Drift 2.34 + drift_dev/build_runner, flutter_riverpod 3.x (manual providers), go_router 17.x, hive 2.x, uuid 4.x, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-06-20-phase1-offline-core-loop-design.md`

## Global Constraints

- **Flutter runner:** all `flutter`/`dart` commands run through `fvm` (e.g. `fvm flutter test`). Pinned version: `3.44.2` (`.fvmrc`).
- **No hardcoded user-facing strings.** Every label/title/button caption resolves through generated `AppLocalizations` (ARB). Languages this phase: `en` (template) + `vi`.
- **Offline only.** No `supabase_flutter`, `dio`, `home_widget`, `connectivity_plus`, or `flutter_local_notifications` imports anywhere in Phase 1 code.
- **Riverpod 3.x idioms.** Use `Notifier`/`NotifierProvider`, `Provider`, `StreamProvider.autoDispose`, `StateProvider`. Do NOT use `StateNotifierProvider`. Manual providers only — no riverpod codegen.
- **Device-user UUID** stamps every snapshot's `userId`. Source: `deviceUserIdProvider`. Never null.
- **Theme tokens (exact):** primary `#534AB7`, success `#1D9E75`, bg light `#FFFFFF` / dark `#0F0F12`, card light `#F6F6F4` / dark `#18181C`, text-primary light `#1A1A1A` / dark `#F0EFEB`, text-secondary `#88877F`. Card radius 12, button radius 8. Defined once in `lib/app/theme.dart`; screens reference these, never inline hex.
- **TDD for logic** (repository, `TodayStats`, serialization, date grouping). **Widget tests** for `snapshot_form` + `tag_picker`. No golden/RTL/integration tests this phase.
- **Android namespace** stays `com.sonhoang.pauz`; flavors add `applicationIdSuffix` (`.dev`, `.qc`, none for prod).
- **iOS native flavor schemes are out of scope** (deferred to Phase 2). iOS runs via target entry point: `fvm flutter run -t lib/main_dev.dart`.
- **Commit after every task** with the message shown in that task's final step.

---

## File Structure

**Foundation**
- `pubspec.yaml` (modify) — Phase 1 dependency set, `generate: true`.
- `analysis_options.yaml` (modify) — exclude generated files.
- `lib/app/env.dart` (create) — `Flavor` enum + `Env` config.
- `lib/app/theme.dart` (create) — `AppColors`, `lightTheme`, `darkTheme`.
- `lib/app/router.dart` (create) — go_router + `StatefulShellRoute` + placeholders.
- `lib/bootstrap.dart` (create) — shared init + `runApp`.
- `lib/main_dev.dart` / `lib/main_qc.dart` / `lib/main_prod.dart` (create) — flavor entry points.
- `lib/main.dart` (delete) — replaced by flavor entry points.
- `android/app/build.gradle.kts` (modify) — product flavors.
- `lib/l10n/app_en.arb` / `lib/l10n/app_vi.arb` (create) — strings.
- `l10n.yaml` (create) — gen-l10n config.

**Data & logic**
- `lib/data/local/converters.dart` (create) — tags/links JSON ↔ `List` (pure).
- `lib/data/local/database.dart` (create) — Drift `Snapshots` + `SyncQueue` + queries.
- `lib/data/local/device_user.dart` (create) — Hive-backed device UUID.
- `lib/data/repositories/snapshot_repository.dart` (create) — CRUD + enqueue.
- `lib/features/stats/today_stats.dart` (create) — `TodayStats.compute` (pure).
- `lib/features/timeline/date_grouping.dart` (create) — group snapshots by day (pure).
- `lib/providers/providers.dart` (create) — all Riverpod providers.

**UI**
- `lib/shared/extensions/datetime_ext.dart` (create) — relative-time formatting.
- `lib/shared/widgets/snapshot_card.dart` (create).
- `lib/shared/widgets/stat_card.dart` (create).
- `lib/features/home/home_screen.dart` (create).
- `lib/features/snapshot/widgets/snapshot_form.dart` (create).
- `lib/features/snapshot/widgets/tag_picker.dart` (create).
- `lib/features/snapshot/snapshot_create_screen.dart` (create).
- `lib/features/snapshot/snapshot_confirm_screen.dart` (create).
- `lib/features/snapshot/snapshot_detail_screen.dart` (create).
- `lib/features/timeline/timeline_screen.dart` (create).

**Tests** mirror under `test/` (paths given per task).

---

## Task 1: Phase 1 dependencies, lints, gitignore

**Files:**
- Modify: `pubspec.yaml`
- Modify: `analysis_options.yaml`
- Modify: `.gitignore`

**Interfaces:**
- Consumes: nothing (first task).
- Produces: a resolvable dependency set every later task imports — `drift`, `hive`/`hive_flutter`, `flutter_riverpod` (3.x), `go_router`, `uuid`, `path_provider`, `path`, `intl`, `flutter_localizations`; dev: `drift_dev`, `build_runner`. `generate: true` enables gen-l10n.

- [ ] **Step 1: Replace the `dependencies:`/`dev_dependencies:`/`flutter:` blocks in `pubspec.yaml`**

Keep `name`, `description`, `publish_to`, `version`, `environment`. Replace the rest with:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  intl: ^0.20.2
  cupertino_icons: ^1.0.8

  # Navigation
  go_router: ^17.3.0

  # State
  flutter_riverpod: ^3.3.2

  # Local DB + cache
  drift: ^2.34.0
  sqlite3_flutter_libs: ^0.6.0+eol
  path_provider: ^2.1.4
  path: ^1.9.0
  hive: ^2.2.3
  hive_flutter: ^1.1.0

  # Utils
  uuid: ^4.4.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  drift_dev: ^2.34.0
  build_runner: ^2.15.0

flutter:
  uses-material-design: true
  generate: true
```

> Phase 2+ packages (`supabase_flutter`, `dio`, `home_widget`, `connectivity_plus`, `flutter_local_notifications`) are intentionally removed to keep the offline boundary clean. They return in their phases.

- [ ] **Step 2: Append generated-file excludes to `analysis_options.yaml`**

After the existing `include:` line, add:

```yaml
analyzer:
  exclude:
    - "**/*.g.dart"
    - "lib/l10n/app_localizations*.dart"
```

- [ ] **Step 3: Ensure `.gitignore` ignores Drift/generated + DS_Store**

Append (skip lines already present):

```gitignore
# Generated
*.g.dart
# macOS
.DS_Store
```

- [ ] **Step 4: Resolve dependencies**

Run: `fvm flutter pub get`
Expected: `Got dependencies!` with no version-solve errors.

- [ ] **Step 5: Analyze (baseline)**

Run: `fvm flutter analyze`
Expected: only pre-existing `lib/main.dart` issues, no dependency errors. (main.dart is replaced in Task 2.)

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml pubspec.lock analysis_options.yaml .gitignore
git commit -m "chore: phase 1 dependency set and lints"
```

---

## Task 2: Env config + flavor entry points + bootstrap

**Files:**
- Create: `lib/app/env.dart`
- Create: `lib/bootstrap.dart`
- Create: `lib/main_dev.dart`, `lib/main_qc.dart`, `lib/main_prod.dart`
- Delete: `lib/main.dart`
- Create: `test/app/env_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `enum Flavor { dev, qc, prod }`; `class Env { final Flavor flavor; final String appName; final Color bannerColor; bool get showBanner; }` with const constructors `Env.dev()`, `Env.qc()`, `Env.prod()`; `Future<void> bootstrap(Env env)`.

- [ ] **Step 1: Write the failing test**

`test/app/env_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/env.dart';

void main() {
  test('dev env has dev flavor, suffixed name, visible banner', () {
    const env = Env.dev();
    expect(env.flavor, Flavor.dev);
    expect(env.appName, 'Pauz Dev');
    expect(env.showBanner, isTrue);
  });

  test('prod env has prod flavor, clean name, no banner', () {
    const env = Env.prod();
    expect(env.flavor, Flavor.prod);
    expect(env.appName, 'Pauz');
    expect(env.showBanner, isFalse);
  });

  test('qc env shows a banner', () {
    expect(const Env.qc().showBanner, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/app/env_test.dart`
Expected: FAIL — `env.dart` / `Env` not found.

- [ ] **Step 3: Create `lib/app/env.dart`**

```dart
import 'package:flutter/material.dart';

enum Flavor { dev, qc, prod }

@immutable
class Env {
  const Env._({
    required this.flavor,
    required this.appName,
    required this.bannerColor,
  });

  const Env.dev()
      : flavor = Flavor.dev,
        appName = 'Pauz Dev',
        bannerColor = const Color(0xFFB7472A);

  const Env.qc()
      : flavor = Flavor.qc,
        appName = 'Pauz QC',
        bannerColor = const Color(0xFF1D9E75);

  const Env.prod()
      : flavor = Flavor.prod,
        appName = 'Pauz',
        bannerColor = const Color(0xFF534AB7);

  final Flavor flavor;
  final String appName;
  final Color bannerColor;

  bool get showBanner => flavor != Flavor.prod;
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/app/env_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Create `lib/bootstrap.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/env.dart';

/// Shared entry used by every flavor. The full app widget is wired in Task 5.
Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      child: _BootstrapApp(env: env),
    ),
  );
}

/// Temporary root until the router + MaterialApp land in Task 5.
class _BootstrapApp extends StatelessWidget {
  const _BootstrapApp({required this.env});
  final Env env;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: env.appName,
      home: Scaffold(body: Center(child: Text(env.appName))),
    );
  }
}
```

- [ ] **Step 6: Create the three entry points**

`lib/main_dev.dart`:

```dart
import 'app/env.dart';
import 'bootstrap.dart';

void main() => bootstrap(const Env.dev());
```

`lib/main_qc.dart`:

```dart
import 'app/env.dart';
import 'bootstrap.dart';

void main() => bootstrap(const Env.qc());
```

`lib/main_prod.dart`:

```dart
import 'app/env.dart';
import 'bootstrap.dart';

void main() => bootstrap(const Env.prod());
```

- [ ] **Step 7: Delete the default counter app**

```bash
git rm lib/main.dart
```

- [ ] **Step 8: Delete the stale default widget test (replaced later)**

The scaffolded `test/widget_test.dart` references the deleted `main.dart`.

```bash
git rm test/widget_test.dart
```

- [ ] **Step 9: Verify analyze + test green**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no issues; env tests pass.

- [ ] **Step 10: Commit**

```bash
git add lib/app/env.dart lib/bootstrap.dart lib/main_dev.dart lib/main_qc.dart lib/main_prod.dart test/app/env_test.dart
git commit -m "feat: flavor env config and entry points"
```

---

## Task 3: Android product flavors (Kotlin DSL)

**Files:**
- Modify: `android/app/build.gradle.kts`

**Interfaces:**
- Consumes: entry points from Task 2.
- Produces: `dev`/`qc`/`prod` Android product flavors; app id suffixes `.dev`, `.qc`, none.

- [ ] **Step 1: Add a flavor dimension + product flavors**

In `android/app/build.gradle.kts`, inside the `android { ... }` block (after `buildTypes { ... }`), add:

```kotlin
    flavorDimensions += "app"
    productFlavors {
        create("dev") {
            dimension = "app"
            applicationIdSuffix = ".dev"
            resValue("string", "app_name", "Pauz Dev")
        }
        create("qc") {
            dimension = "app"
            applicationIdSuffix = ".qc"
            resValue("string", "app_name", "Pauz QC")
        }
        create("prod") {
            dimension = "app"
            resValue("string", "app_name", "Pauz")
        }
    }
```

- [ ] **Step 2: Point the manifest label at the flavor resource**

In `android/app/src/main/AndroidManifest.xml`, set the `<application>` `android:label` to `"@string/app_name"` (replace the existing `android:label="pauz"`).

- [ ] **Step 3: Build the dev flavor to verify config**

Run: `fvm flutter build apk --debug --flavor dev -t lib/main_dev.dart`
Expected: BUILD SUCCESSFUL; APK app id is `com.sonhoang.pauz.dev`.

> If the build machine has no Android toolchain, instead run `cd android && ./gradlew tasks --all | grep -i assembleDev` and confirm `assembleDevDebug` exists, then `cd ..`.

- [ ] **Step 4: Commit**

```bash
git add android/app/build.gradle.kts android/app/src/main/AndroidManifest.xml
git commit -m "build: android dev/qc/prod product flavors"
```

---

## Task 4: Theme (light + dark from mockup tokens)

**Files:**
- Create: `lib/app/theme.dart`
- Create: `test/app/theme_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `abstract class AppColors` with static `Color` constants (`primary`, `success`, `bgLight`, `bgDark`, `cardLight`, `cardDark`, `textPrimaryLight`, `textPrimaryDark`, `textSecondary`); `ThemeData lightTheme`; `ThemeData darkTheme`. Card radius const `kCardRadius = 12.0`, button radius const `kButtonRadius = 8.0`.

- [ ] **Step 1: Write the failing test**

`test/app/theme_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';

void main() {
  test('light theme is light and uses primary seed', () {
    expect(lightTheme.brightness, Brightness.light);
    expect(lightTheme.colorScheme.primary, AppColors.primary);
    expect(lightTheme.scaffoldBackgroundColor, AppColors.bgLight);
  });

  test('dark theme is dark with dark scaffold', () {
    expect(darkTheme.brightness, Brightness.dark);
    expect(darkTheme.scaffoldBackgroundColor, AppColors.bgDark);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/app/theme_test.dart`
Expected: FAIL — `theme.dart` not found.

- [ ] **Step 3: Create `lib/app/theme.dart`**

```dart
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
  final scheme = ColorScheme.fromSeed(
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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/app/theme_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/app/theme.dart test/app/theme_test.dart
git commit -m "feat: light and dark theme from design tokens"
```

---

## Task 5: i18n (gen-l10n) + app shell + router

**Files:**
- Create: `l10n.yaml`
- Create: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb`
- Create: `lib/app/router.dart`
- Modify: `lib/bootstrap.dart`
- Create: `test/app/localization_test.dart`

**Interfaces:**
- Consumes: `lightTheme`/`darkTheme` (Task 4), `Env` (Task 2).
- Produces: generated `AppLocalizations` (import `package:pauz/l10n/app_localizations.dart`); `GoRouter buildRouter()`; bootstrap now renders `MaterialApp.router`. Route paths: `/`, `/timeline`, `/stats`, `/settings`, `/snapshot/create`, `/snapshot/confirm`, `/snapshot/:id`.

- [ ] **Step 1: Create `l10n.yaml`**

```yaml
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
output-class: AppLocalizations
nullable-getter: false
```

- [ ] **Step 2: Create `lib/l10n/app_en.arb`** (Phase 1 strings)

```json
{
  "@@locale": "en",
  "appTitle": "Pauz",
  "homeGreetingEvening": "Good evening",
  "homeFocusToday": "Focus today",
  "homeInterrupted": "Interrupted",
  "homeRecent": "Recent",
  "homeSeeAll": "See all",
  "homeSnapshotNow": "Snapshot now",
  "homeEmpty": "No snapshots yet. Capture your first one before you step away.",
  "createTitle": "New snapshot",
  "createSubtitle": "Capture your context before you step away.",
  "createTask": "What are you working on?",
  "createProgress": "Where did you get to?",
  "createNextStep": "Next step",
  "createSave": "Save snapshot",
  "createCancel": "Cancel",
  "confirmTitle": "Snapshot saved",
  "confirmSubtitle": "You're good to go. Resume the moment you sit back down.",
  "confirmTask": "Task",
  "confirmGotTo": "Got to",
  "confirmNextStep": "Next step",
  "confirmWidgetHint": "Add the Pauz widget to your Lock Screen to resume in one glance.",
  "confirmDone": "Done",
  "resumeWhereLeftOff": "Where you left off",
  "resumeNextStep": "Next step",
  "resumeStart": "Start working",
  "resumePausedAgo": "Paused {time}",
  "@resumePausedAgo": { "placeholders": { "time": {} } },
  "resumeNotFound": "Snapshot not found",
  "resumeBackHome": "Back to home",
  "timelineTitle": "Timeline",
  "timelineToday": "Today",
  "timelineYesterday": "Yesterday",
  "timelineAllTags": "All",
  "timelineEmpty": "Nothing here yet.",
  "navHome": "Home",
  "navTimeline": "Timeline",
  "navStats": "Stats",
  "navSettings": "Settings",
  "comingSoon": "Coming soon",
  "timeJustNow": "just now",
  "timeMinutesAgo": "{count} min ago",
  "@timeMinutesAgo": { "placeholders": { "count": { "type": "int" } } },
  "timeHoursAgo": "{count}h ago",
  "@timeHoursAgo": { "placeholders": { "count": { "type": "int" } } }
}
```

- [ ] **Step 3: Create `lib/l10n/app_vi.arb`** (same keys, Vietnamese)

```json
{
  "@@locale": "vi",
  "appTitle": "Pauz",
  "homeGreetingEvening": "Chào buổi tối",
  "homeFocusToday": "Tập trung hôm nay",
  "homeInterrupted": "Bị ngắt",
  "homeRecent": "Gần đây",
  "homeSeeAll": "Xem tất cả",
  "homeSnapshotNow": "Snapshot ngay",
  "homeEmpty": "Chưa có snapshot nào. Ghi lại cái đầu tiên trước khi bạn rời đi.",
  "createTitle": "Snapshot mới",
  "createSubtitle": "Ghi lại ngữ cảnh trước khi bạn rời đi.",
  "createTask": "Bạn đang làm gì?",
  "createProgress": "Đến đâu rồi?",
  "createNextStep": "Bước tiếp theo",
  "createSave": "Lưu snapshot",
  "createCancel": "Huỷ",
  "confirmTitle": "Đã lưu snapshot",
  "confirmSubtitle": "Xong rồi. Quay lại là tiếp tục được ngay.",
  "confirmTask": "Công việc",
  "confirmGotTo": "Đã đến",
  "confirmNextStep": "Bước tiếp theo",
  "confirmWidgetHint": "Thêm widget Pauz vào Màn hình khoá để tiếp tục chỉ trong một cái nhìn.",
  "confirmDone": "Xong",
  "resumeWhereLeftOff": "Bạn đang dừng ở đâu",
  "resumeNextStep": "Bước tiếp theo",
  "resumeStart": "Bắt đầu làm việc",
  "resumePausedAgo": "Đã tạm dừng {time}",
  "@resumePausedAgo": { "placeholders": { "time": {} } },
  "resumeNotFound": "Không tìm thấy snapshot",
  "resumeBackHome": "Về trang chủ",
  "timelineTitle": "Dòng thời gian",
  "timelineToday": "Hôm nay",
  "timelineYesterday": "Hôm qua",
  "timelineAllTags": "Tất cả",
  "timelineEmpty": "Chưa có gì ở đây.",
  "navHome": "Trang chủ",
  "navTimeline": "Dòng thời gian",
  "navStats": "Thống kê",
  "navSettings": "Cài đặt",
  "comingSoon": "Sắp ra mắt",
  "timeJustNow": "vừa xong",
  "timeMinutesAgo": "{count} phút trước",
  "@timeMinutesAgo": { "placeholders": { "count": { "type": "int" } } },
  "timeHoursAgo": "{count} giờ trước",
  "@timeHoursAgo": { "placeholders": { "count": { "type": "int" } } }
}
```

- [ ] **Step 4: Generate localizations**

Run: `fvm flutter gen-l10n`
Expected: creates `lib/l10n/app_localizations.dart` (+ `_en`/`_vi`). (Also generated automatically on `flutter pub get`/build.)

- [ ] **Step 5: Create a minimal placeholder screen for unbuilt tabs + a router**

`lib/app/router.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/snapshot/snapshot_confirm_screen.dart';
import '../features/snapshot/snapshot_create_screen.dart';
import '../features/snapshot/snapshot_detail_screen.dart';
import '../features/timeline/timeline_screen.dart';
import '../l10n/app_localizations.dart';

GoRouter buildRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navShell) => _ScaffoldWithNav(shell: navShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (c, s) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/timeline', builder: (c, s) => const TimelineScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/stats',
              builder: (c, s) => const _ComingSoonScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/settings',
              builder: (c, s) => const _ComingSoonScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/snapshot/create',
        builder: (c, s) => const SnapshotCreateScreen(),
      ),
      GoRoute(
        path: '/snapshot/confirm',
        builder: (c, s) => SnapshotConfirmScreen(id: s.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/snapshot/:id',
        builder: (c, s) => SnapshotDetailScreen(id: s.pathParameters['id']!),
      ),
    ],
  );
}

class _ScaffoldWithNav extends StatelessWidget {
  const _ScaffoldWithNav({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), label: t.navHome),
          NavigationDestination(icon: const Icon(Icons.view_agenda_outlined), label: t.navTimeline),
          NavigationDestination(icon: const Icon(Icons.bar_chart_outlined), label: t.navStats),
          NavigationDestination(icon: const Icon(Icons.tune_outlined), label: t.navSettings),
        ],
      ),
    );
  }
}

class _ComingSoonScreen extends StatelessWidget {
  const _ComingSoonScreen();
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(AppLocalizations.of(context).comingSoon)));
  }
}
```

> `HomeScreen`, `TimelineScreen`, `SnapshotCreateScreen`, `SnapshotConfirmScreen`, `SnapshotDetailScreen` are created in later tasks. Until then this file will not compile — so the bootstrap rewrite (Step 6) and this router land together with stub screens created in Step 7.

- [ ] **Step 6: Rewrite `lib/bootstrap.dart` to use the router + themes + l10n**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/env.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/providers.dart';

Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [envProvider.overrideWithValue(env)],
      child: const PauzApp(),
    ),
  );
}

class PauzApp extends ConsumerWidget {
  const PauzApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envProvider);
    final locale = ref.watch(localeProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: env.appName,
      debugShowCheckedModeBanner: env.showBanner,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}
```

> `envProvider`, `localeProvider`, `routerProvider` are defined in Task 9 (`providers.dart`). This step's file will compile only after Task 9 + the stub screens exist. To keep tasks independently testable, create temporary stub screens now (Step 7) and the providers in Task 9; the localization test below does not import bootstrap.

- [ ] **Step 7: Create compiling stubs for the five screens** (replaced by their real tasks)

Create each file with a minimal stub so the router compiles. Example `lib/features/home/home_screen.dart`:

```dart
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.shrink());
}
```

Create equivalents: `TimelineScreen` (`lib/features/timeline/timeline_screen.dart`), `SnapshotCreateScreen` (`lib/features/snapshot/snapshot_create_screen.dart`), `SnapshotConfirmScreen` with `const SnapshotConfirmScreen({super.key, required this.id}); final String id;`, `SnapshotDetailScreen` with `const SnapshotDetailScreen({super.key, required this.id}); final String id;`.

- [ ] **Step 8: Write the localization test**

`test/app/localization_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/l10n/app_localizations.dart';

void main() {
  testWidgets('en + vi load and resolve a known key', (tester) async {
    for (final locale in const [Locale('en'), Locale('vi')]) {
      late AppLocalizations t;
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (context) {
          t = AppLocalizations.of(context);
          return const SizedBox();
        }),
      ));
      expect(t.appTitle, 'Pauz');
      expect(t.navHome, isNotEmpty);
    }
  });
}
```

- [ ] **Step 9: Run test to verify it passes**

Run: `fvm flutter test test/app/localization_test.dart`
Expected: PASS. (Providers/bootstrap are not exercised here, so this passes before Task 9.)

- [ ] **Step 10: Commit**

```bash
git add l10n.yaml lib/l10n/ lib/app/router.dart lib/bootstrap.dart lib/features/ test/app/localization_test.dart
git commit -m "feat: i18n (en/vi), router shell, app stubs"
```

---

## Task 6: Tags/links JSON serialization (pure)

**Files:**
- Create: `lib/data/local/converters.dart`
- Create: `test/data/converters_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `String encodeTags(List<String> tags)`, `List<String> decodeTags(String json)`, `String encodeLinks(List<SnapshotLink> links)`, `List<SnapshotLink> decodeLinks(String json)`; `class SnapshotLink { final String label; final String url; const SnapshotLink({required this.label, required this.url}); }` with `==`/`hashCode`.

- [ ] **Step 1: Write the failing test**

`test/data/converters_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/converters.dart';

void main() {
  test('tags round-trip', () {
    const tags = ['iOS', 'Backend'];
    expect(decodeTags(encodeTags(tags)), tags);
  });

  test('empty tags', () {
    expect(decodeTags(encodeTags([])), isEmpty);
  });

  test('malformed tags JSON falls back to empty', () {
    expect(decodeTags('not json'), isEmpty);
    expect(decodeTags('{"a":1}'), isEmpty);
  });

  test('links round-trip', () {
    const links = [SnapshotLink(label: 'PR', url: 'https://x/1')];
    final out = decodeLinks(encodeLinks(links));
    expect(out, links);
  });

  test('malformed links JSON falls back to empty', () {
    expect(decodeLinks('oops'), isEmpty);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/data/converters_test.dart`
Expected: FAIL — `converters.dart` not found.

- [ ] **Step 3: Create `lib/data/local/converters.dart`**

```dart
import 'dart:convert';

class SnapshotLink {
  const SnapshotLink({required this.label, required this.url});
  final String label;
  final String url;

  @override
  bool operator ==(Object other) =>
      other is SnapshotLink && other.label == label && other.url == url;

  @override
  int get hashCode => Object.hash(label, url);
}

String encodeTags(List<String> tags) => jsonEncode(tags);

List<String> decodeTags(String json) {
  try {
    final decoded = jsonDecode(json);
    if (decoded is! List) return [];
    return decoded.whereType<String>().toList();
  } catch (_) {
    return [];
  }
}

String encodeLinks(List<SnapshotLink> links) =>
    jsonEncode([for (final l in links) {'label': l.label, 'url': l.url}]);

List<SnapshotLink> decodeLinks(String json) {
  try {
    final decoded = jsonDecode(json);
    if (decoded is! List) return [];
    return [
      for (final item in decoded)
        if (item is Map && item['label'] is String && item['url'] is String)
          SnapshotLink(label: item['label'] as String, url: item['url'] as String),
    ];
  } catch (_) {
    return [];
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/data/converters_test.dart`
Expected: PASS (5 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/data/local/converters.dart test/data/converters_test.dart
git commit -m "feat: tags/links JSON converters"
```

---

## Task 7: Drift database (schema + queries)

**Files:**
- Create: `lib/data/local/database.dart`
- Create: `test/data/database_test.dart`

**Interfaces:**
- Consumes: nothing (Drift generates the data classes).
- Produces: `class AppDatabase`; generated row class `Snapshot` and `SnapshotsCompanion`, `SyncQueueData` and `SyncQueueCompanion`; methods `Stream<List<Snapshot>> watchRecentSnapshots({int limit})`, `Stream<List<Snapshot>> watchAllSnapshots()`, `Stream<Snapshot?> watchSnapshotById(String id)`, `Future<Snapshot?> getSnapshotById(String id)`, `Future<void> insertSnapshot(SnapshotsCompanion c)`, `Future<void> updateSnapshotRow(SnapshotsCompanion c)`, `Future<int> enqueue(SyncQueueCompanion c)`. Connection helper `LazyDatabase openConnection()`.

- [ ] **Step 1: Write the failing test**

`test/data/database_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('insert then watchRecent emits the row', () async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 's1', userId: 'u1', task: 'Write tests',
      createdAt: 100, updatedAt: 100,
    ));
    final rows = await db.watchRecentSnapshots().first;
    expect(rows.single.task, 'Write tests');
  });

  test('watchRecent orders by createdAt desc', () async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 'a', userId: 'u1', task: 'old', createdAt: 1, updatedAt: 1));
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 'b', userId: 'u1', task: 'new', createdAt: 2, updatedAt: 2));
    final rows = await db.watchRecentSnapshots().first;
    expect(rows.map((r) => r.id).toList(), ['b', 'a']);
  });

  test('enqueue inserts a sync_queue row', () async {
    await db.enqueue(SyncQueueCompanion.insert(
      operation: 'insert', tableName: 'snapshots', rowId: 's1',
      payload: '{}', createdAt: 100));
    final count = await db.select(db.syncQueue).get();
    expect(count, hasLength(1));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/data/database_test.dart`
Expected: FAIL — `database.dart` not found.

- [ ] **Step 3: Create `lib/data/local/database.dart`**

```dart
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

class Snapshots extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get projectId => text().nullable()();
  TextColumn get task => text()();
  TextColumn get progress => text().nullable()();
  TextColumn get nextStep => text().nullable()();
  TextColumn get tags => text().withDefault(const Constant('[]'))();
  TextColumn get links => text().withDefault(const Constant('[]'))();
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get resumedAt => integer().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get operation => text()();
  TextColumn get tableName => text()();
  TextColumn get rowId => text()();
  TextColumn get payload => text()();
  IntColumn get createdAt => integer()();
}

@DriftDatabase(tables: [Snapshots, SyncQueue])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  Stream<List<Snapshot>> watchRecentSnapshots({int limit = 20}) {
    return (select(snapshots)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .watch();
  }

  Stream<List<Snapshot>> watchAllSnapshots() {
    return (select(snapshots)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Stream<Snapshot?> watchSnapshotById(String id) {
    return (select(snapshots)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<Snapshot?> getSnapshotById(String id) {
    return (select(snapshots)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> insertSnapshot(SnapshotsCompanion c) =>
      into(snapshots).insert(c);

  Future<void> updateSnapshotRow(SnapshotsCompanion c) =>
      update(snapshots).replace(c);

  Future<int> enqueue(SyncQueueCompanion c) => into(syncQueue).insert(c);
}

LazyDatabase openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'pauz.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
```

- [ ] **Step 4: Run code generation**

Run: `fvm dart run build_runner build --delete-conflicting-outputs`
Expected: generates `lib/data/local/database.g.dart`; "Succeeded".

- [ ] **Step 5: Run test to verify it passes**

Run: `fvm flutter test test/data/database_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 6: Commit**

```bash
git add lib/data/local/database.dart lib/data/local/database.g.dart test/data/database_test.dart
git commit -m "feat: drift schema (snapshots + sync_queue)"
```

---

## Task 8: Device-user identity (Hive)

**Files:**
- Create: `lib/data/local/device_user.dart`
- Create: `test/data/device_user_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `class DeviceUser { DeviceUser(this._box); Future<String> getOrCreateId(); }` reading/writing key `device_user_id` in a Hive `Box`. Stable across calls.

- [ ] **Step 1: Write the failing test**

`test/data/device_user_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/device_user.dart';

void main() {
  setUp(() => Hive.init('./.dart_tool/hive_test'));
  tearDown(() async => Hive.deleteFromDisk());

  test('creates a uuid once and returns it stably', () async {
    final box = await Hive.openBox<String>('settings_test');
    final user = DeviceUser(box);
    final first = await user.getOrCreateId();
    final second = await user.getOrCreateId();
    expect(first, isNotEmpty);
    expect(first, second);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/data/device_user_test.dart`
Expected: FAIL — `device_user.dart` not found.

- [ ] **Step 3: Create `lib/data/local/device_user.dart`**

```dart
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class DeviceUser {
  DeviceUser(this._box);
  static const _key = 'device_user_id';
  final Box<String> _box;

  Future<String> getOrCreateId() async {
    final existing = _box.get(_key);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = const Uuid().v4();
    await _box.put(_key, id);
    return id;
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/data/device_user_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/local/device_user.dart test/data/device_user_test.dart
git commit -m "feat: device-user uuid in hive"
```

---

## Task 9: SnapshotRepository + providers wiring

**Files:**
- Create: `lib/data/repositories/snapshot_repository.dart`
- Create: `lib/providers/providers.dart`
- Create: `test/data/snapshot_repository_test.dart`

**Interfaces:**
- Consumes: `AppDatabase` + companions (Task 7), `encodeTags`/`encodeLinks`/`SnapshotLink` (Task 6), `DeviceUser` (Task 8), `Env` (Task 2).
- Produces:
  - `class SnapshotRepository` with `SnapshotRepository(this._db, this._deviceUser)`; methods `Future<String> create({required String task, String? progress, String? nextStep, List<String> tags = const [], List<SnapshotLink> links = const []})` (returns new id), `Future<void> markResumed(String id)`, `Stream<List<Snapshot>> watchRecent()`, `Stream<List<Snapshot>> watchAll()`, `Stream<Snapshot?> watchById(String id)`. Uses injectable `int Function() now` (defaults to `DateTime.now().millisecondsSinceEpoch`) for testable timestamps.
  - Providers in `providers.dart`: `envProvider` (throws if not overridden), `databaseProvider`, `settingsBoxProvider`, `deviceUserProvider`, `snapshotRepositoryProvider`, `recentSnapshotsProvider`, `allSnapshotsProvider`, `snapshotByIdProvider` (family), `tagFilterProvider` (`StateProvider<String?>`), `localeProvider` (`NotifierProvider<LocaleNotifier, Locale>`), `routerProvider`.

- [ ] **Step 1: Write the failing repository test**

`test/data/snapshot_repository_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/local/device_user.dart';
import 'package:pauz/data/repositories/snapshot_repository.dart';

void main() {
  late AppDatabase db;
  late SnapshotRepository repo;

  setUp(() async {
    Hive.init('./.dart_tool/hive_repo_test');
    final box = await Hive.openBox<String>('settings_repo');
    db = AppDatabase(NativeDatabase.memory());
    repo = SnapshotRepository(db, DeviceUser(box), now: () => 5000);
  });
  tearDown(() async {
    await db.close();
    await Hive.deleteFromDisk();
  });

  test('create stamps userId + timestamps and enqueues a sync row', () async {
    final id = await repo.create(task: 'Refactor auth', tags: ['Backend']);
    final row = await db.getSnapshotById(id);
    expect(row!.userId, isNotEmpty);
    expect(row.task, 'Refactor auth');
    expect(row.createdAt, 5000);
    expect(row.status, 'active');
    expect(row.isSynced, isFalse);
    final queue = await db.select(db.syncQueue).get();
    expect(queue, hasLength(1));
    expect(queue.single.operation, 'insert');
  });

  test('markResumed sets status + resumedAt and enqueues update', () async {
    final id = await repo.create(task: 'X');
    await repo.markResumed(id);
    final row = await db.getSnapshotById(id);
    expect(row!.status, 'resumed');
    expect(row.resumedAt, 5000);
    final queue = await db.select(db.syncQueue).get();
    expect(queue.map((q) => q.operation), containsAll(['insert', 'update']));
  });

  test('watchRecent emits inserted snapshots', () async {
    await repo.create(task: 'A');
    final rows = await repo.watchRecent().first;
    expect(rows.single.task, 'A');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/data/snapshot_repository_test.dart`
Expected: FAIL — `snapshot_repository.dart` not found.

- [ ] **Step 3: Create `lib/data/repositories/snapshot_repository.dart`**

```dart
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/converters.dart';
import '../local/database.dart';
import '../local/device_user.dart';

class SnapshotRepository {
  SnapshotRepository(this._db, this._deviceUser, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final DeviceUser _deviceUser;
  final int Function() _now;
  static const _uuid = Uuid();

  Future<String> create({
    required String task,
    String? progress,
    String? nextStep,
    List<String> tags = const [],
    List<SnapshotLink> links = const [],
  }) async {
    final id = _uuid.v4();
    final userId = await _deviceUser.getOrCreateId();
    final ts = _now();
    await _db.insertSnapshot(SnapshotsCompanion.insert(
      id: id,
      userId: userId,
      task: task,
      progress: Value(progress),
      nextStep: Value(nextStep),
      tags: Value(encodeTags(tags)),
      links: Value(encodeLinks(links)),
      createdAt: ts,
      updatedAt: ts,
    ));
    await _db.enqueue(SyncQueueCompanion.insert(
      operation: 'insert',
      tableName: 'snapshots',
      rowId: id,
      payload: '{}',
      createdAt: ts,
    ));
    return id;
  }

  Future<void> markResumed(String id) async {
    final existing = await _db.getSnapshotById(id);
    if (existing == null) return;
    final ts = _now();
    await _db.updateSnapshotRow(existing
        .copyWith(status: 'resumed', resumedAt: Value(ts), updatedAt: ts)
        .toCompanion(true));
    await _db.enqueue(SyncQueueCompanion.insert(
      operation: 'update',
      tableName: 'snapshots',
      rowId: id,
      payload: '{}',
      createdAt: ts,
    ));
  }

  Stream<List<Snapshot>> watchRecent() => _db.watchRecentSnapshots();
  Stream<List<Snapshot>> watchAll() => _db.watchAllSnapshots();
  Stream<Snapshot?> watchById(String id) => _db.watchSnapshotById(id);
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/data/snapshot_repository_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Create `lib/providers/providers.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../app/env.dart';
import '../app/router.dart';
import '../data/local/database.dart';
import '../data/local/device_user.dart';
import '../data/repositories/snapshot_repository.dart';

final envProvider = Provider<Env>((ref) => throw UnimplementedError('override in bootstrap'));

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(openConnection());
  ref.onDispose(db.close);
  return db;
});

final settingsBoxProvider = Provider<Box<String>>((ref) {
  throw UnimplementedError('override in bootstrap once Hive is open');
});

final deviceUserProvider = Provider<DeviceUser>((ref) {
  return DeviceUser(ref.watch(settingsBoxProvider));
});

final snapshotRepositoryProvider = Provider<SnapshotRepository>((ref) {
  return SnapshotRepository(
    ref.watch(databaseProvider),
    ref.watch(deviceUserProvider),
  );
});

final recentSnapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>((ref) {
  return ref.watch(snapshotRepositoryProvider).watchRecent();
});

final allSnapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>((ref) {
  return ref.watch(snapshotRepositoryProvider).watchAll();
});

final snapshotByIdProvider =
    StreamProvider.autoDispose.family<Snapshot?, String>((ref, id) {
  return ref.watch(snapshotRepositoryProvider).watchById(id);
});

final tagFilterProvider = StateProvider<String?>((ref) => null);

class LocaleNotifier extends Notifier<Locale> {
  static const _key = 'locale';
  @override
  Locale build() {
    final code = ref.watch(settingsBoxProvider).get(_key);
    return Locale(code ?? 'en');
  }

  void setLocale(String code) {
    ref.read(settingsBoxProvider).put(_key, code);
    state = Locale(code);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

final routerProvider = Provider<GoRouter>((ref) => buildRouter());
```

- [ ] **Step 6: Open Hive in bootstrap and override `settingsBoxProvider`**

In `lib/bootstrap.dart`, update `bootstrap()` to open Hive before `runApp` and override the box provider:

```dart
import 'package:hive_flutter/hive_flutter.dart';
// ...existing imports...

Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final settingsBox = await Hive.openBox<String>('settings');
  runApp(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(env),
        settingsBoxProvider.overrideWithValue(settingsBox),
      ],
      child: const PauzApp(),
    ),
  );
}
```

- [ ] **Step 7: Verify the whole suite compiles + passes**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no analyzer issues; all tests pass.

- [ ] **Step 8: Commit**

```bash
git add lib/data/repositories/snapshot_repository.dart lib/providers/providers.dart lib/bootstrap.dart test/data/snapshot_repository_test.dart
git commit -m "feat: snapshot repository + riverpod providers"
```

---

## Task 10: TodayStats (pure) + datetime extension

**Files:**
- Create: `lib/features/stats/today_stats.dart`
- Create: `lib/shared/extensions/datetime_ext.dart`
- Create: `test/features/today_stats_test.dart`

**Interfaces:**
- Consumes: `Snapshot` (Task 7).
- Produces: `class TodayStats { final Duration focusTime; final int interruptCount; final Duration avgInterrupt; }` + `static TodayStats compute(List<Snapshot> todays)`; helper `List<Snapshot> snapshotsOn(List<Snapshot> all, DateTime day)`. `String relativeTime(AppLocalizations t, int createdAtMillis, {required int nowMillis})` in datetime_ext.

- [ ] **Step 1: Write the failing test**

`test/features/today_stats_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/stats/today_stats.dart';

Snapshot snap(String id, int created, {int? resumed}) => Snapshot(
      id: id, userId: 'u', task: 't', tags: '[]', links: '[]',
      status: resumed == null ? 'active' : 'resumed',
      createdAt: created, updatedAt: created, resumedAt: resumed,
      isSynced: false,
    );

void main() {
  test('empty list yields zeroes', () {
    final s = TodayStats.compute([]);
    expect(s.interruptCount, 0);
    expect(s.focusTime, Duration.zero);
    expect(s.avgInterrupt, Duration.zero);
  });

  test('interrupt count equals number of snapshots', () {
    final s = TodayStats.compute([snap('a', 1000), snap('b', 2000)]);
    expect(s.interruptCount, 2);
  });

  test('avg interrupt averages resumed-minus-created over resumed snaps', () {
    final s = TodayStats.compute([
      snap('a', 1000, resumed: 4000), // 3000ms
      snap('b', 5000, resumed: 6000), // 1000ms
    ]);
    expect(s.avgInterrupt, const Duration(milliseconds: 2000));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/features/today_stats_test.dart`
Expected: FAIL — `today_stats.dart` not found.

- [ ] **Step 3: Create `lib/features/stats/today_stats.dart`**

```dart
import '../../data/local/database.dart';

class TodayStats {
  const TodayStats({
    required this.focusTime,
    required this.interruptCount,
    required this.avgInterrupt,
  });

  final Duration focusTime;
  final int interruptCount;
  final Duration avgInterrupt;

  static TodayStats compute(List<Snapshot> todays) {
    if (todays.isEmpty) {
      return const TodayStats(
        focusTime: Duration.zero,
        interruptCount: 0,
        avgInterrupt: Duration.zero,
      );
    }
    final sorted = [...todays]..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    // Focus time: sum of gaps between consecutive snapshots in the day.
    var focusMs = 0;
    for (var i = 1; i < sorted.length; i++) {
      focusMs += sorted[i].createdAt - sorted[i - 1].createdAt;
    }

    // Average interrupt: mean of (resumedAt - createdAt) over resumed snaps.
    final durations = [
      for (final s in sorted)
        if (s.resumedAt != null) s.resumedAt! - s.createdAt,
    ];
    final avgMs = durations.isEmpty
        ? 0
        : durations.reduce((a, b) => a + b) ~/ durations.length;

    return TodayStats(
      focusTime: Duration(milliseconds: focusMs),
      interruptCount: sorted.length,
      avgInterrupt: Duration(milliseconds: avgMs),
    );
  }
}

List<Snapshot> snapshotsOn(List<Snapshot> all, DateTime day) {
  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  return [
    for (final s in all)
      if (sameDay(DateTime.fromMillisecondsSinceEpoch(s.createdAt), day)) s,
  ];
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/features/today_stats_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Create `lib/shared/extensions/datetime_ext.dart`**

```dart
import '../../l10n/app_localizations.dart';

String relativeTime(AppLocalizations t, int createdAtMillis, {required int nowMillis}) {
  final diffMin = ((nowMillis - createdAtMillis) / 60000).floor();
  if (diffMin < 1) return t.timeJustNow;
  if (diffMin < 60) return t.timeMinutesAgo(diffMin);
  return t.timeHoursAgo((diffMin / 60).floor());
}

String focusLabel(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  return h > 0 ? '${h}h ${m}m' : '${m}m';
}
```

- [ ] **Step 6: Commit**

```bash
git add lib/features/stats/today_stats.dart lib/shared/extensions/datetime_ext.dart test/features/today_stats_test.dart
git commit -m "feat: TodayStats compute + relative-time helpers"
```

---

## Task 11: Date grouping (pure) for Timeline

**Files:**
- Create: `lib/features/timeline/date_grouping.dart`
- Create: `test/features/date_grouping_test.dart`

**Interfaces:**
- Consumes: `Snapshot` (Task 7).
- Produces: `enum DayBucket { today, yesterday, older }`; `class SnapshotGroup { final DateTime day; final List<Snapshot> items; }`; `List<SnapshotGroup> groupByDay(List<Snapshot> snaps, {required DateTime now})` (descending by day); `DayBucket bucketFor(DateTime day, {required DateTime now})`; `List<Snapshot> filterByTag(List<Snapshot> snaps, String? tag)`.

- [ ] **Step 1: Write the failing test**

`test/features/date_grouping_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/timeline/date_grouping.dart';

Snapshot at(int millis, {String tags = '[]'}) => Snapshot(
      id: '$millis', userId: 'u', task: 't', tags: tags, links: '[]',
      status: 'active', createdAt: millis, updatedAt: millis, isSynced: false,
    );

void main() {
  final now = DateTime(2026, 6, 20, 10);
  int ms(DateTime d) => d.millisecondsSinceEpoch;

  test('buckets today/yesterday/older', () {
    expect(bucketFor(DateTime(2026, 6, 20), now: now), DayBucket.today);
    expect(bucketFor(DateTime(2026, 6, 19), now: now), DayBucket.yesterday);
    expect(bucketFor(DateTime(2026, 6, 1), now: now), DayBucket.older);
  });

  test('groups by calendar day, newest first', () {
    final groups = groupByDay([
      at(ms(DateTime(2026, 6, 20, 9))),
      at(ms(DateTime(2026, 6, 20, 8))),
      at(ms(DateTime(2026, 6, 19, 8))),
    ], now: now);
    expect(groups, hasLength(2));
    expect(groups.first.items, hasLength(2));
    expect(groups.first.day.day, 20);
  });

  test('filterByTag keeps matching snapshots; null tag keeps all', () {
    final list = [at(1, tags: '["iOS"]'), at(2, tags: '["Backend"]')];
    expect(filterByTag(list, 'iOS'), hasLength(1));
    expect(filterByTag(list, null), hasLength(2));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/features/date_grouping_test.dart`
Expected: FAIL — `date_grouping.dart` not found.

- [ ] **Step 3: Create `lib/features/timeline/date_grouping.dart`**

```dart
import '../../data/local/converters.dart';
import '../../data/local/database.dart';

enum DayBucket { today, yesterday, older }

class SnapshotGroup {
  const SnapshotGroup({required this.day, required this.items});
  final DateTime day;
  final List<Snapshot> items;
}

DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

DayBucket bucketFor(DateTime day, {required DateTime now}) {
  final d = _dayOf(day);
  final today = _dayOf(now);
  final yesterday = today.subtract(const Duration(days: 1));
  if (d == today) return DayBucket.today;
  if (d == yesterday) return DayBucket.yesterday;
  return DayBucket.older;
}

List<SnapshotGroup> groupByDay(List<Snapshot> snaps, {required DateTime now}) {
  final map = <DateTime, List<Snapshot>>{};
  for (final s in snaps) {
    final day = _dayOf(DateTime.fromMillisecondsSinceEpoch(s.createdAt));
    map.putIfAbsent(day, () => []).add(s);
  }
  final days = map.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final day in days)
      SnapshotGroup(
        day: day,
        items: map[day]!..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      ),
  ];
}

List<Snapshot> filterByTag(List<Snapshot> snaps, String? tag) {
  if (tag == null) return snaps;
  return [
    for (final s in snaps)
      if (decodeTags(s.tags).contains(tag)) s,
  ];
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/features/date_grouping_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/features/timeline/date_grouping.dart test/features/date_grouping_test.dart
git commit -m "feat: timeline date grouping + tag filter"
```

---

## Task 12: Shared widgets (snapshot_card, stat_card)

**Files:**
- Create: `lib/shared/widgets/snapshot_card.dart`
- Create: `lib/shared/widgets/stat_card.dart`

**Interfaces:**
- Consumes: `Snapshot` (Task 7), `AppColors` (Task 4), `decodeTags`/converters (Task 6), `AppLocalizations`.
- Produces: `class SnapshotCard extends StatelessWidget { const SnapshotCard({required this.snapshot, this.onTap}); }`; `class StatCard extends StatelessWidget { const StatCard({required this.label, required this.value, this.accent}); }`.

- [ ] **Step 1: Create `lib/shared/widgets/stat_card.dart`**

```dart
import 'package:flutter/material.dart';
import '../../app/theme.dart';

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.label, required this.value, this.accent});
  final String label;
  final String value;
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Text(value, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
              if (accent != null) ...[
                const SizedBox(height: 6),
                Text(accent!, style: const TextStyle(fontSize: 11.5, color: AppColors.success, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Create `lib/shared/widgets/snapshot_card.dart`**

```dart
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../data/local/database.dart';

class SnapshotCard extends StatelessWidget {
  const SnapshotCard({super.key, required this.snapshot, this.onTap, this.trailing});
  final Snapshot snapshot;
  final VoidCallback? onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(kCardRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(snapshot.task, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary))),
                  if (trailing != null) Text(trailing!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
              if ((snapshot.nextStep ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text('Next · ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    Expanded(child: Text(snapshot.nextStep!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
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

- [ ] **Step 3: Verify analyze passes**

Run: `fvm flutter analyze`
Expected: no issues.

- [ ] **Step 4: Commit**

```bash
git add lib/shared/widgets/
git commit -m "feat: shared snapshot + stat cards"
```

---

## Task 13: Snapshot form + tag picker (widget-tested)

**Files:**
- Create: `lib/features/snapshot/widgets/tag_picker.dart`
- Create: `lib/features/snapshot/widgets/snapshot_form.dart`
- Create: `test/features/snapshot_form_test.dart`

**Interfaces:**
- Consumes: `AppLocalizations`, `AppColors`.
- Produces:
  - `class TagPicker extends StatelessWidget { const TagPicker({required this.options, required this.selected, required this.onToggle}); }`.
  - `class SnapshotForm extends StatefulWidget { const SnapshotForm({required this.onSave}); final void Function(SnapshotDraft) onSave; }`; `class SnapshotDraft { final String task; final String? progress; final String? nextStep; final List<String> tags; }`. Save button disabled until trimmed task non-empty.

- [ ] **Step 1: Write the failing widget test**

`test/features/snapshot_form_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('save disabled until task entered, then fires draft', (tester) async {
    SnapshotDraft? saved;
    await tester.pumpWidget(_host(SnapshotForm(onSave: (d) => saved = d)));
    await tester.pumpAndSettle();

    final saveButton = find.byKey(const Key('save_snapshot'));
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('field_task')), 'Refactor auth');
    await tester.pump();
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);

    await tester.tap(saveButton);
    await tester.pump();
    expect(saved?.task, 'Refactor auth');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/features/snapshot_form_test.dart`
Expected: FAIL — `snapshot_form.dart` not found.

- [ ] **Step 3: Create `lib/features/snapshot/widgets/tag_picker.dart`**

```dart
import 'package:flutter/material.dart';

class TagPicker extends StatelessWidget {
  const TagPicker({super.key, required this.options, required this.selected, required this.onToggle});
  final List<String> options;
  final Set<String> selected;
  final void Function(String) onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tag in options)
          FilterChip(
            label: Text(tag),
            selected: selected.contains(tag),
            onSelected: (_) => onToggle(tag),
          ),
      ],
    );
  }
}
```

- [ ] **Step 4: Create `lib/features/snapshot/widgets/snapshot_form.dart`**

```dart
import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import 'tag_picker.dart';

class SnapshotDraft {
  const SnapshotDraft({required this.task, this.progress, this.nextStep, this.tags = const []});
  final String task;
  final String? progress;
  final String? nextStep;
  final List<String> tags;
}

const _tagOptions = ['iOS', 'Android', 'Backend', 'Design', 'P1'];

class SnapshotForm extends StatefulWidget {
  const SnapshotForm({super.key, required this.onSave});
  final void Function(SnapshotDraft) onSave;

  @override
  State<SnapshotForm> createState() => _SnapshotFormState();
}

class _SnapshotFormState extends State<SnapshotForm> {
  final _task = TextEditingController();
  final _progress = TextEditingController();
  final _next = TextEditingController();
  final _selected = <String>{};

  @override
  void initState() {
    super.initState();
    _task.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _task.dispose();
    _progress.dispose();
    _next.dispose();
    super.dispose();
  }

  bool get _canSave => _task.text.trim().isNotEmpty;

  void _save() {
    widget.onSave(SnapshotDraft(
      task: _task.text.trim(),
      progress: _progress.text.trim().isEmpty ? null : _progress.text.trim(),
      nextStep: _next.text.trim().isEmpty ? null : _next.text.trim(),
      tags: _selected.toList(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        _Label(t.createTask),
        TextField(key: const Key('field_task'), controller: _task, decoration: const InputDecoration(border: OutlineInputBorder())),
        const SizedBox(height: 16),
        _Label(t.createProgress),
        TextField(key: const Key('field_progress'), controller: _progress, maxLines: 2, decoration: const InputDecoration(border: OutlineInputBorder())),
        const SizedBox(height: 16),
        _Label(t.createNextStep),
        TextField(key: const Key('field_next'), controller: _next, maxLines: 2, decoration: const InputDecoration(border: OutlineInputBorder())),
        const SizedBox(height: 16),
        TagPicker(options: _tagOptions, selected: _selected, onToggle: (tag) => setState(() => _selected.contains(tag) ? _selected.remove(tag) : _selected.add(tag))),
        const SizedBox(height: 24),
        FilledButton(key: const Key('save_snapshot'), onPressed: _canSave ? _save : null, child: Text(t.createSave)),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
      );
}
```

- [ ] **Step 5: Run test to verify it passes**

Run: `fvm flutter test test/features/snapshot_form_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/features/snapshot/widgets/ test/features/snapshot_form_test.dart
git commit -m "feat: snapshot form + tag picker with save gating"
```

---

## Task 14: Create + Confirm screens

**Files:**
- Modify: `lib/features/snapshot/snapshot_create_screen.dart` (replace stub)
- Modify: `lib/features/snapshot/snapshot_confirm_screen.dart` (replace stub)

**Interfaces:**
- Consumes: `SnapshotForm`/`SnapshotDraft` (Task 13), `snapshotRepositoryProvider` + `snapshotByIdProvider` (Task 9), `AppLocalizations`, `AppColors`, go_router.
- Produces: working Create flow that saves via repository and routes to `/snapshot/confirm?id=<id>`; Confirm screen reads the saved snapshot and routes home on Done.

- [ ] **Step 1: Implement `lib/features/snapshot/snapshot_create_screen.dart`**

```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import 'widgets/snapshot_form.dart';

class SnapshotCreateScreen extends ConsumerStatefulWidget {
  const SnapshotCreateScreen({super.key});
  @override
  ConsumerState<SnapshotCreateScreen> createState() => _State();
}

class _State extends ConsumerState<SnapshotCreateScreen> {
  int _remaining = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining == 0) return;
      setState(() => _remaining--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _save(SnapshotDraft d) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final id = await ref.read(snapshotRepositoryProvider).create(
            task: d.task, progress: d.progress, nextStep: d.nextStep, tags: d.tags,
          );
      router.go('/snapshot/confirm?id=$id');
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not save. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(onPressed: () => context.pop(), child: Text(t.createCancel)),
        leadingWidth: 88,
        title: Text(t.createTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              avatar: const Icon(Icons.timer_outlined, size: 16, color: AppColors.primary),
              label: Text('0:${_remaining.toString().padLeft(2, '0')}'),
            ),
          ),
        ],
      ),
      body: SnapshotForm(onSave: _save),
    );
  }
}
```

- [ ] **Step 2: Implement `lib/features/snapshot/snapshot_confirm_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class SnapshotConfirmScreen extends ConsumerWidget {
  const SnapshotConfirmScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final snap = ref.watch(snapshotByIdProvider(id));
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              const Icon(Icons.check_circle, color: AppColors.success, size: 72),
              const SizedBox(height: 22),
              Text(t.confirmTitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(t.confirmSubtitle, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 30),
              snap.maybeWhen(
                data: (s) => s == null ? const SizedBox() : Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Recap(label: t.confirmTask, value: s.task),
                        if ((s.progress ?? '').isNotEmpty) _Recap(label: t.confirmGotTo, value: s.progress!),
                        if ((s.nextStep ?? '').isNotEmpty) _Recap(label: t.confirmNextStep, value: s.nextStep!, accent: true),
                      ],
                    ),
                  ),
                ),
                orElse: () => const SizedBox(),
              ),
              const Spacer(),
              FilledButton(onPressed: () => context.go('/'), child: Text(t.confirmDone)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Recap extends StatelessWidget {
  const _Recap({required this.label, required this.value, this.accent = false});
  final String label;
  final String value;
  final bool accent;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: accent ? AppColors.success : AppColors.textSecondary)),
            const SizedBox(height: 5),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
```

- [ ] **Step 3: Verify analyze + full test suite**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no issues; all green.

- [ ] **Step 4: Commit**

```bash
git add lib/features/snapshot/snapshot_create_screen.dart lib/features/snapshot/snapshot_confirm_screen.dart
git commit -m "feat: snapshot create + confirm screens"
```

---

## Task 15: Detail / Resume screen

**Files:**
- Modify: `lib/features/snapshot/snapshot_detail_screen.dart` (replace stub)

**Interfaces:**
- Consumes: `snapshotByIdProvider` (Task 9), `snapshotRepositoryProvider` (Task 9), `relativeTime` (Task 10), `AppLocalizations`, `AppColors`, go_router.
- Produces: Detail/Resume screen; "Start working" calls `markResumed(id)` then routes home; missing id shows not-found state.

- [ ] **Step 1: Implement `lib/features/snapshot/snapshot_detail_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/extensions/datetime_ext.dart';

class SnapshotDetailScreen extends ConsumerWidget {
  const SnapshotDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final snap = ref.watch(snapshotByIdProvider(id));
    return Scaffold(
      appBar: AppBar(),
      body: snap.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _NotFound(t: t),
        data: (s) {
          if (s == null) return _NotFound(t: t);
          final now = DateTime.now().millisecondsSinceEpoch;
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.task, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.2)),
                const SizedBox(height: 12),
                Row(children: [
                  const Icon(Icons.timer_outlined, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(t.resumePausedAgo(relativeTime(t, s.createdAt, nowMillis: now)), style: const TextStyle(color: AppColors.textSecondary)),
                ]),
                if ((s.progress ?? '').isNotEmpty) ...[
                  const SizedBox(height: 30),
                  Text(t.resumeWhereLeftOff.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Text(s.progress!, style: const TextStyle(fontSize: 15, height: 1.55, color: AppColors.textSecondary)),
                ],
                if ((s.nextStep ?? '').isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(kCardRadius),
                      border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.resumeNextStep.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.success)),
                        const SizedBox(height: 10),
                        Text(s.nextStep!, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, height: 1.4)),
                      ],
                    ),
                  ),
                ],
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                  onPressed: () async {
                    await ref.read(snapshotRepositoryProvider).markResumed(id);
                    if (context.mounted) context.go('/');
                  },
                  child: Text(t.resumeStart),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.t});
  final AppLocalizations t;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t.resumeNotFound),
          const SizedBox(height: 12),
          TextButton(onPressed: () => context.go('/'), child: Text(t.resumeBackHome)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verify analyze + tests**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no issues; green.

- [ ] **Step 3: Commit**

```bash
git add lib/features/snapshot/snapshot_detail_screen.dart
git commit -m "feat: snapshot detail/resume screen"
```

---

## Task 16: Home screen

**Files:**
- Modify: `lib/features/home/home_screen.dart` (replace stub)

**Interfaces:**
- Consumes: `recentSnapshotsProvider` (Task 9), `TodayStats`/`snapshotsOn` (Task 10), `focusLabel`/`relativeTime` (Task 10), `StatCard`/`SnapshotCard` (Task 12), `AppLocalizations`, go_router.
- Produces: Home with greeting/date, two stat cards, "Snapshot now" CTA → `/snapshot/create`, recent list with empty state.

- [ ] **Step 1: Implement `lib/features/home/home_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/extensions/datetime_ext.dart';
import '../../shared/widgets/snapshot_card.dart';
import '../../shared/widgets/stat_card.dart';
import '../stats/today_stats.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final recent = ref.watch(recentSnapshotsProvider);
    final now = DateTime.now();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          children: [
            Text(t.homeGreetingEvening, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
            Text(DateFormat.MMMMEEEEd().format(now), style: const TextStyle(fontSize: 14, color: Color(0xFF88877F))),
            const SizedBox(height: 20),
            recent.maybeWhen(
              data: (list) {
                final today = snapshotsOn(list, now);
                final stats = TodayStats.compute(today);
                return Row(children: [
                  StatCard(label: t.homeFocusToday, value: focusLabel(stats.focusTime)),
                  const SizedBox(width: 12),
                  StatCard(label: t.homeInterrupted, value: '${stats.interruptCount}×'),
                ]);
              },
              orElse: () => const SizedBox(height: 92),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => context.go('/snapshot/create'),
              icon: const Icon(Icons.pause),
              label: Text(t.homeSnapshotNow),
            ),
            const SizedBox(height: 22),
            Text(t.homeRecent.toUpperCase(), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF88877F))),
            const SizedBox(height: 12),
            recent.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
              error: (_, __) => Text(t.homeEmpty),
              data: (list) => list.isEmpty
                  ? Padding(padding: const EdgeInsets.all(24), child: Text(t.homeEmpty, textAlign: TextAlign.center))
                  : Column(children: [
                      for (final s in list)
                        SnapshotCard(
                          snapshot: s,
                          trailing: relativeTime(t, s.createdAt, nowMillis: now.millisecondsSinceEpoch),
                          onTap: () => context.go('/snapshot/${s.id}'),
                        ),
                    ]),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify analyze + tests**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no issues; green.

- [ ] **Step 3: Commit**

```bash
git add lib/features/home/home_screen.dart
git commit -m "feat: home screen with stats + recent list"
```

---

## Task 17: Timeline screen

**Files:**
- Modify: `lib/features/timeline/timeline_screen.dart` (replace stub)

**Interfaces:**
- Consumes: `allSnapshotsProvider` + `tagFilterProvider` (Task 9), `groupByDay`/`bucketFor`/`filterByTag` (Task 11), `SnapshotCard` (Task 12), `decodeTags` (Task 6), `AppLocalizations`, go_router.
- Produces: Timeline grouped by day with a tag filter row and empty state.

- [ ] **Step 1: Implement `lib/features/timeline/timeline_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/local/converters.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/widgets/snapshot_card.dart';
import 'date_grouping.dart';

class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  String _header(AppLocalizations t, DateTime day, DateTime now) {
    switch (bucketFor(day, now: now)) {
      case DayBucket.today:
        return t.timelineToday;
      case DayBucket.yesterday:
        return t.timelineYesterday;
      case DayBucket.older:
        return DateFormat.MMMMd().format(day);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final all = ref.watch(allSnapshotsProvider);
    final tag = ref.watch(tagFilterProvider);
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: Text(t.timelineTitle)),
      body: all.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(t.timelineEmpty)),
        data: (list) {
          final tags = {for (final s in list) ...decodeTags(s.tags)}.toList()..sort();
          final filtered = filterByTag(list, tag);
          final groups = groupByDay(filtered, now: now);
          return Column(
            children: [
              if (tags.isNotEmpty)
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(t.timelineAllTags),
                          selected: tag == null,
                          onSelected: (_) => ref.read(tagFilterProvider.notifier).state = null,
                        ),
                      ),
                      for (final tg in tags)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(tg),
                            selected: tag == tg,
                            onSelected: (_) => ref.read(tagFilterProvider.notifier).state = tg,
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: groups.isEmpty
                    ? Center(child: Text(t.timelineEmpty))
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final g in groups) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                              child: Text(_header(t, g.day, now), style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF88877F))),
                            ),
                            for (final s in g.items)
                              SnapshotCard(snapshot: s, onTap: () => context.go('/snapshot/${s.id}')),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
```

- [ ] **Step 2: Verify analyze + full suite**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no issues; all tests pass.

- [ ] **Step 3: Manual smoke (optional but recommended)**

Run: `fvm flutter run -t lib/main_dev.dart`
Walk: create a snapshot → confirm → home shows it → open → Start working → Timeline shows it grouped under "Today". Toggle a tag filter.

- [ ] **Step 4: Commit**

```bash
git add lib/features/timeline/timeline_screen.dart
git commit -m "feat: timeline screen grouped by day with tag filter"
```

---

## Self-Review

**Spec coverage:**
- §3.1 Foundation (flavors/env/router/theme/i18n) → Tasks 1–5. iOS native flavor split deliberately deferred (noted in Global Constraints).
- §4 Data layer (Drift schema, SyncQueue, device-user, repository, serialization) → Tasks 6–9.
- §5 State layer (providers, stats, locale, tag filter) → Tasks 9–11.
- §6 Screens (Home, Create, Confirm, Detail/Resume, Timeline) → Tasks 12–17.
- §7 Error handling (empty states, save validation, DB-failure SnackBar, malformed JSON, bad deep-link id, timer-never-blocks) → form gating (Task 13), create SnackBar (Task 14), not-found (Task 15), converters fallback (Task 6), Home/Timeline empty states (Tasks 16–17), timer stops at 0 (Task 14).
- §8 Testing (TDD logic + widget-test forms) → tests in Tasks 2,4,5,6,7,8,9,10,11,13.
- §9 Dependencies reconciliation → Task 1.
- §10 Phase boundary (inert SyncQueue, device-user re-stamp hook) → SyncQueue built inert (Task 7), enqueued (Task 9); re-stamp is a Phase 2 obligation, not built here.

**Placeholder scan:** No TBD/TODO; every code step shows complete code; the "stub" screens in Task 5 are explicitly real compiling code replaced by later tasks.

**Type consistency:** `SnapshotRepository.create/markResumed`, provider names (`snapshotRepositoryProvider`, `recentSnapshotsProvider`, `allSnapshotsProvider`, `snapshotByIdProvider`, `tagFilterProvider`, `localeProvider`, `envProvider`, `settingsBoxProvider`, `routerProvider`), `SnapshotDraft`, `TagPicker`, `groupByDay/bucketFor/filterByTag`, `TodayStats.compute/snapshotsOn`, `relativeTime/focusLabel` are used consistently across tasks. Drift generates `Snapshot`, `SnapshotsCompanion`, `SyncQueueCompanion` consumed in Tasks 9–17.

**Note on stub screens (Task 5):** the router imports five screens; they're created as stubs in Task 5 so the app compiles, then replaced in Tasks 14–17. This is the one place tasks touch the same files — intentional and called out.
