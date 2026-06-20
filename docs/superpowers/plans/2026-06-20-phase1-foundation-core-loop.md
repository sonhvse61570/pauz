# Pauz Phase 1 — Foundation & Core Offline Loop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the offline-only core of Pauz — create, view, resume, and browse work snapshots — on a flavored, internationalized, local-first Flutter foundation, with zero network dependency.

**Architecture:** Local-first. Drift (SQLite) is the single source of truth for UI; Riverpod streams Drift queries into screens; a thin `SnapshotRepository` mediates writes. No Supabase, auth, or sync in this phase — snapshots are owned by a locally-generated `deviceUserId` (Hive) that Phase 2 will reconcile with a real auth user. The full app shell (3 flavors, env config, gen-l10n i18n with `en`+`vi`, light+dark theme, go_router) is built now because retrofitting it later is expensive.

**Tech Stack:** Flutter (FVM-pinned), Dart ≥3.3, Drift, Hive, Riverpod, go_router, gen-l10n, uuid, flutter_flavorizr.

## Global Constraints

- **Flutter via FVM**: run all Flutter/Dart commands through `fvm` (e.g. `fvm flutter ...`, `fvm dart ...`). The binary lives at `/Users/sonhoangofficial/fvm/default/bin/flutter`.
- **Bundle IDs / app names**: dev → `app.pauz.dev` "Pauz Dev"; qc → `app.pauz.qc` "Pauz QC"; prod → `app.pauz` "Pauz". (Overview doc says `app.pauz.ios`/`app.pauz.android`; flavor doc is authoritative — use `app.pauz` base with `.dev`/`.qc` suffixes.)
- **Primary color** `#534AB7` (purple); **Success** `#1D9E75` (teal). Dark bg `#0F0F12`, dark card `#18181C`, dark text `#F0EFEB`. Light bg `#FFFFFF`, light card `#F6F6F4`, light text `#1A1A1A`. Secondary text `#88877F`. Borders 0.5px, low-opacity.
- **No hardcoded display strings** — every user-visible string goes through gen-l10n ARB files. `app_en.arb` is the template (most complete); missing keys fall back to `en`.
- **RTL-ready** — use directional layout APIs (`EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`), never `left`/`right`. (Hebrew translation lands later; the code must be RTL-correct now.)
- **Dark mode is first-class** — every screen must render correctly in both `ThemeData` brightnesses; design provides both.
- **Timestamps stored as int millis since epoch** in Drift (`createdAt`, `updatedAt`, `resumedAt`).
- **Drift `schemaVersion` starts at 1**; every future schema change bumps it and adds an `onUpgrade` branch.
- **TDD**: write the failing test first, watch it fail, implement minimally, watch it pass, commit. Run `fvm dart run build_runner build --delete-conflicting-outputs` after any change to Drift tables, Riverpod-generated code, or ARB files.

---

## File Structure

Files created in this phase (responsibility in parentheses):

```
pubspec.yaml                          (Phase 1 dependency set)
l10n.yaml                             (gen-l10n config)
analysis_options.yaml                 (lints: forbid hardcoded strings later)
.gitignore                            (ignore env/, generated, build)
env/example.json                      (committed secrets template)
env/dev.json env/qc.json env/prod.json (uncommitted; placeholders this phase)

lib/
├── main_dev.dart  main_qc.dart  main_prod.dart   (flavor entry points)
├── bootstrap.dart                    (shared init: Hive, deviceUserId, runApp)
├── app/
│   ├── env.dart                      (Flavor enum + Env config)
│   ├── theme.dart                    (AppColors + light/dark ThemeData)
│   ├── router.dart                   (go_router config + deep-link routes)
│   └── pauz_app.dart                 (root MaterialApp.router widget)
├── l10n/
│   ├── app_en.arb                    (template)
│   └── app_vi.arb
├── data/
│   └── local/
│       ├── database.dart             (Drift schema + queries; AppDatabase)
│       └── database.g.dart           (generated)
├── data/repositories/
│   └── snapshot_repository.dart      (local create/update/resume)
├── domain/
│   ├── snapshot_x.dart               (extensions on Drift Snapshot row)
│   └── today_stats.dart             (focus/interrupt computation)
├── providers/
│   ├── app_providers.dart            (database, deviceUserId, repository)
│   ├── snapshot_providers.dart       (snapshotsProvider, todayStatsProvider)
│   └── locale_provider.dart          (runtime locale + Hive persistence)
├── features/
│   ├── home/home_screen.dart
│   ├── snapshot/
│   │   ├── snapshot_create_screen.dart
│   │   ├── snapshot_confirm_screen.dart
│   │   ├── snapshot_detail_screen.dart
│   │   └── widgets/snapshot_form.dart  tag_picker.dart  countdown_timer.dart
│   ├── timeline/timeline_screen.dart
│   └── shell/{app_shell.dart, placeholder_screen.dart}
└── shared/
    ├── widgets/{snapshot_card.dart, stat_card.dart, primary_button.dart, env_banner.dart}
    └── extensions/datetime_ext.dart

test/
├── app/env_test.dart
├── domain/today_stats_test.dart
├── data/snapshot_repository_test.dart
├── providers/locale_provider_test.dart
└── features/snapshot/snapshot_form_test.dart
```

Screens deferred to later phases (Stats, Settings, Auth, Onboarding) appear as a tappable `PlaceholderScreen` so the 4-tab nav matches the design without dead buttons.

---

### Task 1: Phase 1 dependencies & lints

**Files:**
- Modify: `pubspec.yaml`
- Modify: `analysis_options.yaml`
- Create: `.gitignore` (append if exists)

**Interfaces:**
- Consumes: nothing (first task).
- Produces: a resolvable dependency set every later task imports — `drift`, `hive_flutter`, `flutter_riverpod`, `riverpod_annotation`, `go_router`, `uuid`, `intl`, `flutter_localizations`; dev: `drift_dev`, `build_runner`, `riverpod_generator`, `custom_lint`, `riverpod_lint`, `flutter_flavorizr`.

- [ ] **Step 1: Replace `pubspec.yaml` dependency block**

Replace the `dependencies:` and `dev_dependencies:` sections (keep `name`, `description`, `publish_to`, `version`, `environment`) with:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  intl: any
  cupertino_icons: ^1.0.6

  # Navigation
  go_router: ^13.2.0

  # State
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5

  # Local DB + cache
  drift: ^2.18.0
  sqlite3_flutter_libs: ^0.5.20
  path_provider: ^2.1.3
  path: ^1.9.0
  hive_flutter: ^1.1.0

  # Utils
  uuid: ^4.4.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

  # Code generation
  drift_dev: ^2.18.0
  build_runner: ^2.4.9
  riverpod_generator: ^2.4.0
  custom_lint: ^0.6.4
  riverpod_lint: ^2.3.10

  # Native flavor generation
  flutter_flavorizr: ^2.2.3

flutter:
  uses-material-design: true
  generate: true
```

> Supabase/dio/analytics/widget packages are intentionally **out of Phase 1** — they arrive in their own phases. `generate: true` turns on gen-l10n.

- [ ] **Step 2: Enable riverpod lints in `analysis_options.yaml`**

Append below the existing `include:` line:

```yaml
analyzer:
  plugins:
    - custom_lint
  exclude:
    - "**/*.g.dart"
    - "lib/l10n/app_localizations*.dart"
```

- [ ] **Step 3: Ensure `.gitignore` covers env + generated artifacts**

Create or append `.gitignore` with:

```gitignore
# Pauz secrets — never commit
/env/dev.json
/env/qc.json
/env/prod.json

# Flutter/Dart build
/build/
.dart_tool/
.fvm/
*.iml
.DS_Store
```

- [ ] **Step 4: Resolve dependencies**

Run: `fvm flutter pub get`
Expected: `Got dependencies!` with no version-solve errors.

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml pubspec.lock analysis_options.yaml .gitignore
git commit -m "chore: phase 1 dependency set and lints"
```

---

### Task 2: Flavors, Env config, entry points & bootstrap

**Files:**
- Create: `lib/app/env.dart`
- Create: `lib/bootstrap.dart`
- Create: `lib/main_dev.dart`, `lib/main_qc.dart`, `lib/main_prod.dart`
- Create: `lib/app/pauz_app.dart` (minimal placeholder, fleshed out in Task 10)
- Create: `env/example.json`, `env/dev.json`, `env/qc.json`, `env/prod.json`
- Modify: `pubspec.yaml` (add `flavorizr` config block)
- Delete: `lib/main.dart` (replaced by flavor entry points)
- Test: `test/app/env_test.dart`

**Interfaces:**
- Consumes: dependency set from Task 1.
- Produces:
  - `enum Flavor { dev, qc, prod }`
  - `class Env` with static fields `flavor`, `supabaseUrl`, `supabaseAnonKey`, `appName`, getter `isProd`, and `static void init(Flavor)`.
  - `Future<void> bootstrap(Flavor flavor)` — the shared startup used by all three entry points.

- [ ] **Step 1: Write the failing test for `Env.init`**

`test/app/env_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/env.dart';

void main() {
  test('Env.init(dev) sets dev app name and is not prod', () {
    Env.init(Flavor.dev);
    expect(Env.flavor, Flavor.dev);
    expect(Env.appName, 'Pauz Dev');
    expect(Env.isProd, isFalse);
  });

  test('Env.init(prod) sets prod app name and isProd true', () {
    Env.init(Flavor.prod);
    expect(Env.flavor, Flavor.prod);
    expect(Env.appName, 'Pauz');
    expect(Env.isProd, isTrue);
  });

  test('dev and qc share the same Supabase URL source', () {
    Env.init(Flavor.dev);
    final devUrl = Env.supabaseUrl;
    Env.init(Flavor.qc);
    expect(Env.supabaseUrl, devUrl); // both read SUPABASE_URL_SHARED
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `fvm flutter test test/app/env_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:pauz/app/env.dart'`.

- [ ] **Step 3: Implement `lib/app/env.dart`**

```dart
enum Flavor { dev, qc, prod }

/// Per-flavor configuration. dev + qc share one Supabase backend
/// (read from *_SHARED dart-defines); prod is isolated.
class Env {
  static late Flavor flavor;
  static late String supabaseUrl;
  static late String supabaseAnonKey;
  static late String appName;

  static bool get isProd => flavor == Flavor.prod;

  static void init(Flavor f) {
    flavor = f;
    switch (f) {
      case Flavor.dev:
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED');
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED');
        appName = 'Pauz Dev';
      case Flavor.qc:
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED');
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED');
        appName = 'Pauz QC';
      case Flavor.prod:
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_PROD');
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_PROD');
        appName = 'Pauz';
    }
  }
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `fvm flutter test test/app/env_test.dart`
Expected: PASS (3 tests). Dart-defines are empty strings in test, so `supabaseUrl` is `''` — the equality assertion still holds.

- [ ] **Step 5: Create env JSON files**

`env/example.json` (committed):

```jsonc
{
  "SUPABASE_URL_SHARED": "https://YOUR-SHARED.supabase.co",
  "SUPABASE_KEY_SHARED": "your-shared-anon-key",
  "SUPABASE_URL_PROD": "https://YOUR-PROD.supabase.co",
  "SUPABASE_KEY_PROD": "your-prod-anon-key"
}
```

`env/dev.json`, `env/qc.json`, `env/prod.json` (gitignored — placeholders for Phase 1; Phase 2 fills real values):

```jsonc
{
  "SUPABASE_URL_SHARED": "",
  "SUPABASE_KEY_SHARED": "",
  "SUPABASE_URL_PROD": "",
  "SUPABASE_KEY_PROD": ""
}
```

- [ ] **Step 6: Write `lib/bootstrap.dart`**

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import 'app/env.dart';
import 'app/pauz_app.dart';

const String kSettingsBox = 'settings';
const String kDeviceUserIdKey = 'deviceUserId';

/// Shared startup for all three flavors. Initializes Env + Hive, ensures a
/// stable local user id exists (Phase 2 reconciles it with the auth user),
/// then runs the app inside a Riverpod scope.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  Env.init(flavor);

  await Hive.initFlutter();
  final settings = await Hive.openBox(kSettingsBox);
  if (settings.get(kDeviceUserIdKey) == null) {
    await settings.put(kDeviceUserIdKey, const Uuid().v4());
  }

  runApp(const ProviderScope(child: PauzApp()));
}
```

- [ ] **Step 7: Write the three entry points and a temporary `PauzApp`**

`lib/main_dev.dart`:

```dart
import 'app/env.dart';
import 'bootstrap.dart';

void main() => bootstrap(Flavor.dev);
```

`lib/main_qc.dart`:

```dart
import 'app/env.dart';
import 'bootstrap.dart';

void main() => bootstrap(Flavor.qc);
```

`lib/main_prod.dart`:

```dart
import 'app/env.dart';
import 'bootstrap.dart';

void main() => bootstrap(Flavor.prod);
```

`lib/app/pauz_app.dart` (temporary — replaced in Task 10):

```dart
import 'package:flutter/material.dart';

import 'env.dart';

class PauzApp extends StatelessWidget {
  const PauzApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Env.appName,
      home: Scaffold(body: Center(child: Text(Env.appName))),
    );
  }
}
```

Then delete the default scaffold: `rm lib/main.dart`.

- [ ] **Step 8: Add the `flavorizr` config to `pubspec.yaml`**

Append at the end of `pubspec.yaml`:

```yaml
flavorizr:
  app:
    android:
      flavorDimensions: "flavor"
    ios:
  flavors:
    dev:
      app:
        name: "Pauz Dev"
      android:
        applicationId: "app.pauz.dev"
      ios:
        bundleId: "app.pauz.dev"
    qc:
      app:
        name: "Pauz QC"
      android:
        applicationId: "app.pauz.qc"
      ios:
        bundleId: "app.pauz.qc"
    prod:
      app:
        name: "Pauz"
      android:
        applicationId: "app.pauz"
      ios:
        bundleId: "app.pauz"
```

- [ ] **Step 9: Generate native flavor config**

Run: `fvm flutter pub run flutter_flavorizr -p android:androidManifest,android:buildGradle,ios:xcconfig,ios:plist,ios:buildTargets,ios:schema`
Expected: completes, generating `android/app/build.gradle` product flavors and iOS schemes/xcconfigs.

> If flavorizr overwrites `lib/main_*.dart` with its own templates, restore the versions from Steps 6–7 (ours call `bootstrap`, not flavorizr's generated `App` widget).

- [ ] **Step 10: Verify the app builds and runs on dev flavor**

Run: `fvm flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=env/dev.json`
Expected: app launches showing "Pauz Dev" centered. Stop with `q`.

- [ ] **Step 11: Run full test + analyze**

Run: `fvm flutter test test/app/env_test.dart && fvm flutter analyze`
Expected: tests PASS; analyze reports no errors (warnings about unused temporary `PauzApp` are acceptable).

- [ ] **Step 12: Commit**

```bash
git add pubspec.yaml lib/ env/example.json test/app/env_test.dart .gitignore android/ ios/
git commit -m "feat: 3 flavors, Env config, bootstrap and entry points"
```

---

### Task 3: Theme (light + dark) & color tokens

**Files:**
- Create: `lib/app/theme.dart`
- Test: `test/app/theme_test.dart`

**Interfaces:**
- Consumes: nothing app-specific.
- Produces:
  - `abstract class AppColors` with `static const Color primary`, `success`, `darkBg`, `darkCard`, `darkText`, `lightBg`, `lightCard`, `lightText`, `secondaryText`.
  - `abstract class AppTheme` with `static ThemeData light()` and `static ThemeData dark()`.

- [ ] **Step 1: Write the failing test**

`test/app/theme_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';

void main() {
  test('primary and success tokens match the design spec', () {
    expect(AppColors.primary, const Color(0xFF534AB7));
    expect(AppColors.success, const Color(0xFF1D9E75));
  });

  test('light and dark themes carry the right brightness and seed', () {
    expect(AppTheme.light().brightness, Brightness.light);
    expect(AppTheme.dark().brightness, Brightness.dark);
    expect(AppTheme.dark().scaffoldBackgroundColor, AppColors.darkBg);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/app/theme_test.dart`
Expected: FAIL — `app/theme.dart` does not exist.

- [ ] **Step 3: Implement `lib/app/theme.dart`**

```dart
import 'package:flutter/material.dart';

abstract class AppColors {
  static const Color primary = Color(0xFF534AB7);
  static const Color success = Color(0xFF1D9E75);

  static const Color darkBg = Color(0xFF0F0F12);
  static const Color darkCard = Color(0xFF18181C);
  static const Color darkText = Color(0xFFF0EFEB);

  static const Color lightBg = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF6F6F4);
  static const Color lightText = Color(0xFF1A1A1A);

  static const Color secondaryText = Color(0xFF88877F);
}

abstract class AppTheme {
  static ThemeData light() => _base(Brightness.light)
    ..noSuchMethod; // placeholder removed below

  static ThemeData dark() => _base(Brightness.dark);

  static ThemeData _base(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    ).copyWith(
      primary: AppColors.primary,
      secondary: AppColors.success,
      surface: isDark ? AppColors.darkCard : AppColors.lightCard,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      fontFamily: null, // system font (SF Pro on iOS)
    );
  }
}
```

> Remove the `..noSuchMethod` placeholder line — it was only to show where `light()` returns. The real `light()` body is just `=> _base(Brightness.light);`.

Final `light()`/`dark()`:

```dart
  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/app/theme_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/app/theme.dart test/app/theme_test.dart
git commit -m "feat: light and dark theme with design color tokens"
```

---

### Task 4: Internationalization (gen-l10n, en + vi)

**Files:**
- Create: `l10n.yaml`
- Create: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb`
- Test: `test/l10n/l10n_test.dart`

**Interfaces:**
- Consumes: `generate: true` from Task 1.
- Produces: generated `L10n` class (`import 'package:pauz/l10n/app_localizations.dart'`) with getters used by every screen, accessed via `L10n.of(context)`. Locales: `Locale('en')`, `Locale('vi')`.

- [ ] **Step 1: Create `l10n.yaml`**

```yaml
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
output-class: L10n
nullable-getter: false
```

- [ ] **Step 2: Create `lib/l10n/app_en.arb` (template — all Phase 1 keys)**

```json
{
  "@@locale": "en",
  "appTitle": "Pauz",
  "tagline": "Pause the chaos. Resume with clarity.",
  "greetingEvening": "Good evening, {name}",
  "@greetingEvening": { "placeholders": { "name": {} } },
  "focusToday": "Focus today",
  "interrupted": "Interrupted",
  "allResumed": "all resumed",
  "snapshotNow": "Snapshot now",
  "recent": "Recent",
  "seeAll": "See all",
  "navHome": "Home",
  "navTimeline": "Timeline",
  "navStats": "Stats",
  "navSettings": "Settings",
  "newSnapshot": "New snapshot",
  "cancel": "Cancel",
  "captureContext": "Capture your context before you step away.",
  "fieldTask": "What are you working on?",
  "fieldProgress": "Where did you get to?",
  "fieldNextStep": "Next step",
  "saveSnapshot": "Save snapshot",
  "snapshotSaved": "Snapshot saved",
  "snapshotSavedBody": "You're good to go. Resume the moment you sit back down.",
  "recapTask": "Task",
  "recapGotTo": "Got to",
  "recapNextStep": "Next step",
  "widgetHint": "Add the Pauz widget to your Lock Screen to resume in one glance.",
  "done": "Done",
  "back": "Back",
  "whereYouLeftOff": "Where you left off",
  "startWorking": "Start working",
  "pausedAgo": "Paused {duration} ago",
  "@pausedAgo": { "placeholders": { "duration": {} } },
  "next": "Next",
  "timelineTitle": "Timeline",
  "today": "Today",
  "yesterday": "Yesterday",
  "emptyTimelineTitle": "No snapshots yet",
  "emptyTimelineBody": "Your saved context will show up here.",
  "comingSoon": "Coming soon",
  "minutesAgo": "{count}m ago",
  "@minutesAgo": { "placeholders": { "count": {} } },
  "hoursAgo": "{count}h ago",
  "@hoursAgo": { "placeholders": { "count": {} } },
  "justNow": "just now",
  "tagFilterAll": "All"
}
```

- [ ] **Step 3: Create `lib/l10n/app_vi.arb`**

```json
{
  "@@locale": "vi",
  "appTitle": "Pauz",
  "tagline": "Tạm dừng hỗn loạn. Tiếp tục rõ ràng.",
  "greetingEvening": "Chào buổi tối, {name}",
  "focusToday": "Tập trung hôm nay",
  "interrupted": "Bị ngắt",
  "allResumed": "đều đã tiếp tục",
  "snapshotNow": "Snapshot ngay",
  "recent": "Gần đây",
  "seeAll": "Xem tất cả",
  "navHome": "Trang chủ",
  "navTimeline": "Dòng thời gian",
  "navStats": "Thống kê",
  "navSettings": "Cài đặt",
  "newSnapshot": "Snapshot mới",
  "cancel": "Hủy",
  "captureContext": "Ghi lại ngữ cảnh trước khi bạn rời đi.",
  "fieldTask": "Bạn đang làm gì?",
  "fieldProgress": "Đến đâu rồi?",
  "fieldNextStep": "Bước tiếp theo",
  "saveSnapshot": "Lưu snapshot",
  "snapshotSaved": "Đã lưu snapshot",
  "snapshotSavedBody": "Bạn đã sẵn sàng. Tiếp tục ngay khi ngồi lại.",
  "recapTask": "Công việc",
  "recapGotTo": "Đã tới",
  "recapNextStep": "Bước tiếp theo",
  "widgetHint": "Thêm widget Pauz vào Màn hình khóa để tiếp tục chỉ trong một cái nhìn.",
  "done": "Xong",
  "back": "Quay lại",
  "whereYouLeftOff": "Bạn đang dừng ở",
  "startWorking": "Bắt đầu làm việc",
  "pausedAgo": "Tạm dừng {duration} trước",
  "next": "Tiếp",
  "timelineTitle": "Dòng thời gian",
  "today": "Hôm nay",
  "yesterday": "Hôm qua",
  "emptyTimelineTitle": "Chưa có snapshot",
  "emptyTimelineBody": "Ngữ cảnh bạn lưu sẽ hiện ở đây.",
  "comingSoon": "Sắp ra mắt",
  "minutesAgo": "{count} phút trước",
  "hoursAgo": "{count} giờ trước",
  "justNow": "vừa xong",
  "tagFilterAll": "Tất cả"
}
```

- [ ] **Step 4: Generate localizations**

Run: `fvm flutter gen-l10n`
Expected: creates `lib/l10n/app_localizations.dart` (and `_en`, `_vi`). Confirm the file exists.

- [ ] **Step 5: Write the failing test**

`test/l10n/l10n_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/l10n/app_localizations.dart';

void main() {
  test('English lookups resolve', () {
    final en = L10nEn();
    expect(en.snapshotNow, 'Snapshot now');
    expect(en.greetingEvening('Sam'), 'Good evening, Sam');
  });

  test('Vietnamese lookups resolve', () {
    final vi = L10nVi();
    expect(vi.snapshotNow, 'Snapshot ngay');
  });

  test('supportedLocales includes en and vi', () {
    expect(L10n.supportedLocales, contains(const Locale('en')));
    expect(L10n.supportedLocales, contains(const Locale('vi')));
  });
}
```

> `L10nEn`/`L10nVi` are the gen-l10n class names derived from `output-class: L10n`. If gen-l10n produced different names, adjust the imports/instantiation to match the generated file (check `app_localizations_en.dart`). Add `import 'package:flutter/widgets.dart';` for `Locale`.

- [ ] **Step 6: Run to verify it passes**

Run: `fvm flutter test test/l10n/l10n_test.dart`
Expected: PASS (3 tests). If it fails on class names, open the generated file and align names, then rerun.

- [ ] **Step 7: Commit**

```bash
git add l10n.yaml lib/l10n/ test/l10n/
git commit -m "feat: gen-l10n i18n scaffold with en and vi"
```

---

### Task 5: Drift database schema, queries & provider

**Files:**
- Create: `lib/data/local/database.dart`
- Create: `lib/data/local/database.g.dart` (generated)
- Create: `lib/providers/app_providers.dart` (database + deviceUserId providers)
- Test: `test/data/database_test.dart`

**Interfaces:**
- Consumes: dependencies from Task 1, `kSettingsBox`/`kDeviceUserIdKey` from `bootstrap.dart`.
- Produces:
  - Drift tables `Snapshots`, `Projects`, `SyncQueue` → generated row classes `Snapshot`, `Project`, `SyncQueueData` and companions `SnapshotsCompanion`, etc.
  - `class AppDatabase` with methods:
    - `Stream<List<Snapshot>> watchRecentSnapshots(String userId, {int limit = 3})`
    - `Stream<List<Snapshot>> watchAllSnapshots(String userId)`
    - `Future<Snapshot?> getSnapshot(String id)`
    - `Future<void> upsertSnapshot(SnapshotsCompanion companion)`
    - `Future<void> markResumed(String id, int resumedAtMillis)`
  - `final databaseProvider = Provider<AppDatabase>((ref) => ...)` and `final deviceUserIdProvider = Provider<String>((ref) => ...)` in `app_providers.dart`.

- [ ] **Step 1: Write `lib/data/local/database.dart`**

```dart
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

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

class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get color => text().withDefault(const Constant('#534AB7'))();
  IntColumn get createdAt => integer()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get operation => text()(); // insert | update | delete
  TextColumn get tableName => text()();
  TextColumn get rowId => text()();
  TextColumn get payload => text()();
  IntColumn get createdAt => integer()();
}

@DriftDatabase(tables: [Snapshots, Projects, SyncQueue])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // Future schema changes branch here, e.g. if (from < 2) {...}
        },
      );

  Stream<List<Snapshot>> watchRecentSnapshots(String userId, {int limit = 3}) {
    return (select(snapshots)
          ..where((s) => s.userId.equals(userId))
          ..orderBy([(s) => OrderingTerm.desc(s.createdAt)])
          ..limit(limit))
        .watch();
  }

  Stream<List<Snapshot>> watchAllSnapshots(String userId) {
    return (select(snapshots)
          ..where((s) => s.userId.equals(userId))
          ..orderBy([(s) => OrderingTerm.desc(s.createdAt)]))
        .watch();
  }

  Future<Snapshot?> getSnapshot(String id) {
    return (select(snapshots)..where((s) => s.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> upsertSnapshot(SnapshotsCompanion companion) {
    return into(snapshots).insertOnConflictUpdate(companion);
  }

  Future<void> markResumed(String id, int resumedAtMillis) {
    return (update(snapshots)..where((s) => s.id.equals(id))).write(
      SnapshotsCompanion(
        status: const Value('resumed'),
        resumedAt: Value(resumedAtMillis),
        updatedAt: Value(resumedAtMillis),
        isSynced: const Value(false),
      ),
    );
  }
}

LazyDatabase _open() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'pauz.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
```

- [ ] **Step 2: Generate Drift code**

Run: `fvm dart run build_runner build --delete-conflicting-outputs`
Expected: writes `lib/data/local/database.g.dart` with no errors.

- [ ] **Step 3: Write the failing test (in-memory DB)**

`test/data/database_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:drift/drift.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('inserted snapshot appears in watchRecentSnapshots', () async {
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: 'a',
      userId: 'u1',
      task: 'Write test',
      createdAt: 100,
      updatedAt: 100,
    ));

    final rows = await db.watchRecentSnapshots('u1').first;
    expect(rows, hasLength(1));
    expect(rows.first.task, 'Write test');
  });

  test('markResumed sets status and resumedAt', () async {
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: 'a', userId: 'u1', task: 't', createdAt: 100, updatedAt: 100,
    ));
    await db.markResumed('a', 500);

    final row = await db.getSnapshot('a');
    expect(row!.status, 'resumed');
    expect(row.resumedAt, 500);
  });

  test('watchRecentSnapshots is scoped per user', () async {
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: 'a', userId: 'u1', task: 'mine', createdAt: 100, updatedAt: 100));
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: 'b', userId: 'u2', task: 'other', createdAt: 100, updatedAt: 100));

    final rows = await db.watchRecentSnapshots('u1').first;
    expect(rows.map((r) => r.task), ['mine']);
  });
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/data/database_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Create `lib/providers/app_providers.dart`**

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../bootstrap.dart';
import '../data/local/database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// The stable local user id created in bootstrap(). Phase 2 will override this
/// with the authenticated Supabase user id.
final deviceUserIdProvider = Provider<String>((ref) {
  final box = Hive.box(kSettingsBox);
  return box.get(kDeviceUserIdKey) as String;
});
```

- [ ] **Step 6: Analyze + commit**

Run: `fvm flutter analyze lib/data lib/providers`
Expected: no errors.

```bash
git add lib/data/local/ lib/providers/app_providers.dart test/data/
git commit -m "feat: Drift schema, queries and database providers"
```

---

### Task 6: Domain extensions (tags, links, timestamps)

**Files:**
- Create: `lib/domain/snapshot_x.dart`
- Test: `test/domain/snapshot_x_test.dart`

**Interfaces:**
- Consumes: generated `Snapshot` row class from Task 5.
- Produces: extension `SnapshotX on Snapshot` with:
  - `List<String> get tagList` (decodes the `tags` JSON array)
  - `List<SnapshotLink> get linkList` (decodes `links` JSON → objects)
  - `DateTime get createdAtDate`, `DateTime? get resumedAtDate`
  - `bool get isResumed`
  - top-level `class SnapshotLink { final String label; final String url; ... }` with `toJson`/`fromJson`, and helpers `String encodeTags(List<String>)`, `String encodeLinks(List<SnapshotLink>)`.

- [ ] **Step 1: Write the failing test**

`test/domain/snapshot_x_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/domain/snapshot_x.dart';

Snapshot _row({String tags = '[]', String links = '[]', int? resumedAt}) {
  return Snapshot(
    id: 'a', userId: 'u', task: 't', tags: tags, links: links,
    status: 'active', createdAt: 1000, updatedAt: 1000,
    resumedAt: resumedAt, isSynced: false,
  );
}

void main() {
  test('tagList decodes a JSON array', () {
    expect(_row(tags: '["iOS","P1"]').tagList, ['iOS', 'P1']);
    expect(_row().tagList, isEmpty);
  });

  test('linkList decodes label/url objects', () {
    final links = _row(links: '[{"label":"PR","url":"https://x"}]').linkList;
    expect(links.single.label, 'PR');
    expect(links.single.url, 'https://x');
  });

  test('createdAtDate converts millis and isResumed reflects resumedAt', () {
    expect(_row().createdAtDate, DateTime.fromMillisecondsSinceEpoch(1000));
    expect(_row().isResumed, isFalse);
    expect(_row(resumedAt: 2000).isResumed, isTrue);
  });

  test('encodeTags round-trips', () {
    expect(encodeTags(['a', 'b']), '["a","b"]');
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/domain/snapshot_x_test.dart`
Expected: FAIL — `snapshot_x.dart` not found.

- [ ] **Step 3: Implement `lib/domain/snapshot_x.dart`**

```dart
import 'dart:convert';

import '../data/local/database.dart';

class SnapshotLink {
  const SnapshotLink({required this.label, required this.url});

  final String label;
  final String url;

  factory SnapshotLink.fromJson(Map<String, dynamic> json) => SnapshotLink(
        label: json['label'] as String? ?? '',
        url: json['url'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {'label': label, 'url': url};
}

String encodeTags(List<String> tags) => jsonEncode(tags);

String encodeLinks(List<SnapshotLink> links) =>
    jsonEncode(links.map((l) => l.toJson()).toList());

extension SnapshotX on Snapshot {
  List<String> get tagList {
    final decoded = jsonDecode(tags);
    return (decoded as List).cast<String>();
  }

  List<SnapshotLink> get linkList {
    final decoded = jsonDecode(links) as List;
    return decoded
        .map((e) => SnapshotLink.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  DateTime get createdAtDate => DateTime.fromMillisecondsSinceEpoch(createdAt);

  DateTime? get resumedAtDate => resumedAt == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(resumedAt!);

  bool get isResumed => resumedAt != null;
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/domain/snapshot_x_test.dart`
Expected: PASS (4 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/domain/snapshot_x.dart test/domain/snapshot_x_test.dart
git commit -m "feat: snapshot domain extensions for tags, links, timestamps"
```

---

### Task 7: SnapshotRepository (local create / resume)

**Files:**
- Create: `lib/data/repositories/snapshot_repository.dart`
- Modify: `lib/providers/app_providers.dart` (add `snapshotRepositoryProvider`)
- Test: `test/data/snapshot_repository_test.dart`

**Interfaces:**
- Consumes: `AppDatabase` (Task 5), `encodeTags`/`SnapshotLink`/`encodeLinks` (Task 6).
- Produces:
  - `class SnapshotRepository` constructed with `AppDatabase db`, `String userId`, and an injectable `String Function() idGenerator` + `int Function() nowMillis` (for test determinism), with:
    - `Future<Snapshot> create({required String task, String? progress, String? nextStep, List<String> tags = const [], List<SnapshotLink> links = const [], String? projectId})`
    - `Future<void> markResumed(String id)`
  - `final snapshotRepositoryProvider = Provider<SnapshotRepository>((ref) => ...)`.

- [ ] **Step 1: Write the failing test**

`test/data/snapshot_repository_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/repositories/snapshot_repository.dart';
import 'package:pauz/domain/snapshot_x.dart';

void main() {
  late AppDatabase db;
  late SnapshotRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    var counter = 0;
    repo = SnapshotRepository(
      db: db,
      userId: 'u1',
      idGenerator: () => 'id-${counter++}',
      nowMillis: () => 4242,
    );
  });
  tearDown(() => db.close());

  test('create persists a snapshot owned by the user, unsynced and active',
      () async {
    final snap = await repo.create(
      task: 'Refactor auth', progress: 'half', nextStep: 'add mutex',
      tags: ['Backend', 'P1'],
    );

    expect(snap.id, 'id-0');
    expect(snap.userId, 'u1');
    expect(snap.status, 'active');
    expect(snap.isSynced, isFalse);
    expect(snap.createdAt, 4242);
    expect(snap.tagList, ['Backend', 'P1']);

    final stored = await db.getSnapshot('id-0');
    expect(stored!.task, 'Refactor auth');
  });

  test('markResumed flips status to resumed with a timestamp', () async {
    final snap = await repo.create(task: 't');
    await repo.markResumed(snap.id);

    final stored = await db.getSnapshot(snap.id);
    expect(stored!.status, 'resumed');
    expect(stored.resumedAt, 4242);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/data/snapshot_repository_test.dart`
Expected: FAIL — repository file not found.

- [ ] **Step 3: Implement `lib/data/repositories/snapshot_repository.dart`**

```dart
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/snapshot_x.dart';
import '../local/database.dart';

class SnapshotRepository {
  SnapshotRepository({
    required this.db,
    required this.userId,
    String Function()? idGenerator,
    int Function()? nowMillis,
  })  : _id = idGenerator ?? (() => const Uuid().v4()),
        _now = nowMillis ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase db;
  final String userId;
  final String Function() _id;
  final int Function() _now;

  Future<Snapshot> create({
    required String task,
    String? progress,
    String? nextStep,
    List<String> tags = const [],
    List<SnapshotLink> links = const [],
    String? projectId,
  }) async {
    final id = _id();
    final now = _now();
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: id,
      userId: userId,
      task: task,
      progress: Value(progress),
      nextStep: Value(nextStep),
      projectId: Value(projectId),
      tags: Value(encodeTags(tags)),
      links: Value(encodeLinks(links)),
      createdAt: now,
      updatedAt: now,
    ));
    final created = await db.getSnapshot(id);
    return created!;
  }

  Future<void> markResumed(String id) => db.markResumed(id, _now());
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/data/snapshot_repository_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Add `snapshotRepositoryProvider` to `lib/providers/app_providers.dart`**

Append:

```dart
import '../data/repositories/snapshot_repository.dart';

final snapshotRepositoryProvider = Provider<SnapshotRepository>((ref) {
  return SnapshotRepository(
    db: ref.watch(databaseProvider),
    userId: ref.watch(deviceUserIdProvider),
  );
});
```

- [ ] **Step 6: Commit**

```bash
git add lib/data/repositories/ lib/providers/app_providers.dart test/data/snapshot_repository_test.dart
git commit -m "feat: SnapshotRepository with local create and resume"
```

---

### Task 8: TodayStats computation

**Files:**
- Create: `lib/domain/today_stats.dart`
- Test: `test/domain/today_stats_test.dart`

**Interfaces:**
- Consumes: `Snapshot` row (Task 5), `SnapshotX` (Task 6).
- Produces:
  - `class TodayStats { final Duration focusTime; final int interruptCount; final Duration avgInterruptDuration; }`
  - `static TodayStats compute(List<Snapshot> snapshots, {required DateTime now})` — filters to `now`'s calendar day, sums gaps under 4h as focus time, counts interrupts, averages interrupt durations of resumed snapshots.

- [ ] **Step 1: Write the failing test**

`test/domain/today_stats_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/domain/today_stats.dart';

Snapshot _snap(String id, DateTime created, {DateTime? resumed}) {
  return Snapshot(
    id: id, userId: 'u', task: 't', tags: '[]', links: '[]',
    status: 'active',
    createdAt: created.millisecondsSinceEpoch,
    updatedAt: created.millisecondsSinceEpoch,
    resumedAt: resumed?.millisecondsSinceEpoch,
    isSynced: false,
  );
}

void main() {
  final now = DateTime(2026, 6, 20, 18, 0);

  test('empty list yields zero stats', () {
    final s = TodayStats.compute([], now: now);
    expect(s.focusTime, Duration.zero);
    expect(s.interruptCount, 0);
  });

  test('focus time sums gaps under 4h between today snapshots', () {
    final s = TodayStats.compute([
      _snap('a', DateTime(2026, 6, 20, 9, 0)),
      _snap('b', DateTime(2026, 6, 20, 10, 0)), // +1h
      _snap('c', DateTime(2026, 6, 20, 11, 30)), // +1h30
    ], now: now);
    expect(s.focusTime, const Duration(hours: 2, minutes: 30));
    expect(s.interruptCount, 3);
  });

  test('gaps of 4h or more are excluded (overnight / long breaks)', () {
    final s = TodayStats.compute([
      _snap('a', DateTime(2026, 6, 20, 8, 0)),
      _snap('b', DateTime(2026, 6, 20, 13, 0)), // +5h -> excluded
    ], now: now);
    expect(s.focusTime, Duration.zero);
  });

  test('snapshots from other days are ignored', () {
    final s = TodayStats.compute([
      _snap('a', DateTime(2026, 6, 19, 9, 0)),
      _snap('b', DateTime(2026, 6, 20, 9, 0)),
    ], now: now);
    expect(s.interruptCount, 1);
  });

  test('avgInterruptDuration averages resumed snapshots only', () {
    final s = TodayStats.compute([
      _snap('a', DateTime(2026, 6, 20, 9, 0),
          resumed: DateTime(2026, 6, 20, 9, 10)), // 10m
      _snap('b', DateTime(2026, 6, 20, 10, 0),
          resumed: DateTime(2026, 6, 20, 10, 20)), // 20m
      _snap('c', DateTime(2026, 6, 20, 11, 0)), // not resumed
    ], now: now);
    expect(s.avgInterruptDuration, const Duration(minutes: 15));
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/domain/today_stats_test.dart`
Expected: FAIL — `today_stats.dart` not found.

- [ ] **Step 3: Implement `lib/domain/today_stats.dart`**

```dart
import '../data/local/database.dart';
import 'snapshot_x.dart';

class TodayStats {
  const TodayStats({
    required this.focusTime,
    required this.interruptCount,
    required this.avgInterruptDuration,
  });

  final Duration focusTime;
  final int interruptCount;
  final Duration avgInterruptDuration;

  static const _maxFocusGap = Duration(hours: 4);

  static TodayStats compute(List<Snapshot> snapshots, {required DateTime now}) {
    bool sameDay(DateTime a) =>
        a.year == now.year && a.month == now.month && a.day == now.day;

    final today = snapshots
        .where((s) => sameDay(s.createdAtDate))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    var focus = Duration.zero;
    for (var i = 1; i < today.length; i++) {
      final gap = today[i].createdAtDate.difference(today[i - 1].createdAtDate);
      if (gap < _maxFocusGap) focus += gap;
    }

    final resumed = today.where((s) => s.isResumed).toList();
    final totalInterrupt = resumed.fold<Duration>(
      Duration.zero,
      (acc, s) => acc + s.resumedAtDate!.difference(s.createdAtDate),
    );
    final avg = resumed.isEmpty
        ? Duration.zero
        : Duration(
            milliseconds: totalInterrupt.inMilliseconds ~/ resumed.length);

    return TodayStats(
      focusTime: focus,
      interruptCount: today.length,
      avgInterruptDuration: avg,
    );
  }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/domain/today_stats_test.dart`
Expected: PASS (5 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/domain/today_stats.dart test/domain/today_stats_test.dart
git commit -m "feat: TodayStats focus time and interrupt computation"
```

---

### Task 9: Snapshot & stats Riverpod providers + datetime extension

**Files:**
- Create: `lib/providers/snapshot_providers.dart`
- Create: `lib/shared/extensions/datetime_ext.dart`
- Test: `test/providers/snapshot_providers_test.dart`
- Test: `test/shared/datetime_ext_test.dart`

**Interfaces:**
- Consumes: `databaseProvider`, `deviceUserIdProvider` (Task 5/7), `AppDatabase.watchRecentSnapshots`/`watchAllSnapshots`, `TodayStats` (Task 8).
- Produces:
  - `final recentSnapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>(...)`
  - `final allSnapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>(...)`
  - `final todayStatsProvider = Provider.autoDispose<TodayStats>(...)` (derives from `allSnapshotsProvider`)
  - `extension DateTimeAgo on DateTime { String relativeLabel(L10n l10n, {DateTime? now}); }` returning "just now" / "Nm ago" / "Nh ago".

- [ ] **Step 1: Write the failing datetime test**

`test/shared/datetime_ext_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/shared/extensions/datetime_ext.dart';

void main() {
  final l10n = L10nEn();
  final now = DateTime(2026, 6, 20, 12, 0);

  test('under a minute is just now', () {
    expect(now.subtract(const Duration(seconds: 30)).relativeLabel(l10n, now: now),
        'just now');
  });

  test('minutes ago', () {
    expect(now.subtract(const Duration(minutes: 12)).relativeLabel(l10n, now: now),
        '12m ago');
  });

  test('hours ago', () {
    expect(now.subtract(const Duration(hours: 3)).relativeLabel(l10n, now: now),
        '3h ago');
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/shared/datetime_ext_test.dart`
Expected: FAIL — extension file not found.

- [ ] **Step 3: Implement `lib/shared/extensions/datetime_ext.dart`**

```dart
import '../../l10n/app_localizations.dart';

extension DateTimeAgo on DateTime {
  String relativeLabel(L10n l10n, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(this);
    if (diff.inMinutes < 1) return l10n.justNow;
    if (diff.inMinutes < 60) return l10n.minutesAgo(diff.inMinutes);
    return l10n.hoursAgo(diff.inHours);
  }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/shared/datetime_ext_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Implement `lib/providers/snapshot_providers.dart`**

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database.dart';
import '../domain/today_stats.dart';
import 'app_providers.dart';

final recentSnapshotsProvider =
    StreamProvider.autoDispose<List<Snapshot>>((ref) {
  final db = ref.watch(databaseProvider);
  final userId = ref.watch(deviceUserIdProvider);
  return db.watchRecentSnapshots(userId);
});

final allSnapshotsProvider =
    StreamProvider.autoDispose<List<Snapshot>>((ref) {
  final db = ref.watch(databaseProvider);
  final userId = ref.watch(deviceUserIdProvider);
  return db.watchAllSnapshots(userId);
});

final todayStatsProvider = Provider.autoDispose<TodayStats>((ref) {
  final snapshots = ref.watch(allSnapshotsProvider).valueOrNull ?? const [];
  return TodayStats.compute(snapshots, now: DateTime.now());
});
```

- [ ] **Step 6: Write a provider integration test (override database + userId)**

`test/providers/snapshot_providers_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/providers/app_providers.dart';
import 'package:pauz/providers/snapshot_providers.dart';
import 'package:drift/drift.dart';

void main() {
  test('recentSnapshotsProvider streams rows for the device user', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: 'a', userId: 'u1', task: 'hello', createdAt: 1, updatedAt: 1));

    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      deviceUserIdProvider.overrideWithValue('u1'),
    ]);
    addTearDown(container.dispose);

    final rows =
        await container.read(recentSnapshotsProvider.future);
    expect(rows.single.task, 'hello');
  });
}
```

- [ ] **Step 7: Run to verify it passes**

Run: `fvm flutter test test/providers/snapshot_providers_test.dart`
Expected: PASS (1 test).

- [ ] **Step 8: Commit**

```bash
git add lib/providers/snapshot_providers.dart lib/shared/extensions/ test/providers/ test/shared/
git commit -m "feat: snapshot/stats providers and relative-time extension"
```

---

### Task 10: Locale provider + root app (router-ready MaterialApp)

**Files:**
- Modify: `lib/app/pauz_app.dart` (replace temporary version)
- Create: `lib/providers/locale_provider.dart`
- Test: `test/providers/locale_provider_test.dart`

**Interfaces:**
- Consumes: `AppTheme` (Task 3), `L10n` (Task 4), `kSettingsBox` (Task 2), `routerProvider` (defined here as a placeholder until Task 11; this task wires `MaterialApp.router`).
- Produces:
  - `final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>(...)` with `LocaleNotifier.setLocale(String code)` persisting to Hive.
  - `class PauzApp extends ConsumerWidget` building `MaterialApp.router` with both themes, `L10n.localizationsDelegates`, `L10n.supportedLocales`, and `locale: ref.watch(localeProvider)`.

> This task depends on `routerProvider` from Task 11. Implement Task 11 first if executing strictly in order, OR stub `routerProvider` here and replace its body in Task 11. To keep the dependency forward-only, **do Task 11 before wiring `MaterialApp.router`** — Steps below assume `routerProvider` exists. If it doesn't yet, temporarily use `home:` with a `SizedBox` and switch to `.router` at the end of Task 11.

- [ ] **Step 1: Write the failing locale test**

`test/providers/locale_provider_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:pauz/bootstrap.dart';
import 'package:pauz/providers/locale_provider.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

void main() {
  setUp(() async {
    Hive.init('.dart_tool/test_hive');
    await Hive.openBox(kSettingsBox);
  });
  tearDown(() async => Hive.deleteFromDisk());

  test('defaults to en when nothing stored', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(localeProvider), const Locale('en'));
  });

  test('setLocale updates state and persists to Hive', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).setLocale('vi');
    expect(container.read(localeProvider), const Locale('vi'));
    expect(Hive.box(kSettingsBox).get('locale'), 'vi');
  });
}
```

> If `Hive.init` path handling is awkward in the test sandbox, use `Hive.initFlutter` is not available in pure unit tests — `Hive.init('.dart_tool/test_hive')` writes to a temp dir and `deleteFromDisk` cleans it. No `path_provider` mock is needed because we call `Hive.init` directly. Remove the unused `path_provider_platform_interface` import if analyzer flags it.

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/providers/locale_provider_test.dart`
Expected: FAIL — `locale_provider.dart` not found.

- [ ] **Step 3: Implement `lib/providers/locale_provider.dart`**

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../bootstrap.dart';

const _localeKey = 'locale';

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(_load());

  static Locale _load() {
    final code =
        Hive.box(kSettingsBox).get(_localeKey, defaultValue: 'en') as String;
    return Locale(code);
  }

  void setLocale(String code) {
    Hive.box(kSettingsBox).put(_localeKey, code);
    state = Locale(code);
  }
}

final localeProvider =
    StateNotifierProvider<LocaleNotifier, Locale>((ref) => LocaleNotifier());
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/providers/locale_provider_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Replace `lib/app/pauz_app.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';
import '../router.dart' show routerProvider;
import 'env.dart';
import 'theme.dart';

class PauzApp extends ConsumerWidget {
  const PauzApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: Env.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      locale: locale,
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      routerConfig: router,
    );
  }
}
```

> The import `'../router.dart'` is wrong relative to `lib/app/`; the router lives at `lib/app/router.dart`. Use `import 'router.dart' show routerProvider;`. Fix this import to `import 'router.dart';`.

- [ ] **Step 6: Commit (after Task 11 provides `routerProvider`)**

> Defer the commit of `pauz_app.dart` until Task 11 compiles. If executing strictly task-by-task, commit only `locale_provider.dart` and its test now:

```bash
git add lib/providers/locale_provider.dart test/providers/locale_provider_test.dart
git commit -m "feat: runtime locale provider persisted to Hive"
```

---

### Task 11: Router, app shell & placeholder screens

**Files:**
- Create: `lib/app/router.dart`
- Create: `lib/features/shell/app_shell.dart`
- Create: `lib/features/shell/placeholder_screen.dart`
- Create: `lib/shared/widgets/env_banner.dart`
- Test: `test/app/router_test.dart`

**Interfaces:**
- Consumes: screen widgets from Tasks 12–16 (`HomeScreen`, `SnapshotCreateScreen`, `SnapshotConfirmScreen`, `SnapshotDetailScreen`, `TimelineScreen`). Those are built later; this task references them, so create thin stub widgets now and let later tasks flesh them out. Each stub: `class HomeScreen extends StatelessWidget { ... Scaffold(body: SizedBox()); }` in its final file location.
- Produces:
  - `final routerProvider = Provider<GoRouter>((ref) => ...)` with routes: `/` (shell → Home tab), `/timeline`, `/stats` (placeholder), `/settings` (placeholder), `/snapshot/create`, `/snapshot/confirm`, `/snapshot/:id`. Deep-link scheme `pauz://snapshot/:id` resolves to the same `:id` route.
  - `class AppShell` — a `StatefulShellRoute`/`NavigationBar` host rendering the 4 bottom-nav tabs from the design.
  - `class EnvBanner` — orange corner ribbon shown when `!Env.isProd`.

- [ ] **Step 1: Create stub screen files (filled in later tasks)**

Create each with a minimal scaffold so the router compiles:

`lib/features/home/home_screen.dart`:
```dart
import 'package:flutter/material.dart';
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.shrink());
}
```

Repeat the same stub pattern (matching class name) for:
- `lib/features/timeline/timeline_screen.dart` → `TimelineScreen`
- `lib/features/snapshot/snapshot_create_screen.dart` → `SnapshotCreateScreen`
- `lib/features/snapshot/snapshot_confirm_screen.dart` → `SnapshotConfirmScreen({required this.snapshotId})` with a `final String snapshotId;` field
- `lib/features/snapshot/snapshot_detail_screen.dart` → `SnapshotDetailScreen({required this.id})` with a `final String id;` field

- [ ] **Step 2: Create `lib/features/shell/placeholder_screen.dart`**

```dart
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text(l10n.comingSoon)),
    );
  }
}
```

- [ ] **Step 3: Create `lib/shared/widgets/env_banner.dart`**

```dart
import 'package:flutter/material.dart';

import '../../app/env.dart';

/// Wraps [child] with a corner ribbon on non-prod flavors so you can never
/// confuse environments. RTL-safe via the default Banner location.
class EnvBanner extends StatelessWidget {
  const EnvBanner({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Env.isProd) return child;
    return Banner(
      message: Env.flavor == Flavor.dev ? 'DEV' : 'QC',
      location: BannerLocation.topEnd,
      color: const Color(0xFFE8833A),
      child: child,
    );
  }
}
```

- [ ] **Step 4: Create `lib/features/shell/app_shell.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';

/// Hosts the 4-tab bottom navigation. [navigationShell] comes from
/// go_router's StatefulShellRoute and preserves per-tab state.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l10n.navHome),
          NavigationDestination(
              icon: const Icon(Icons.view_agenda_outlined),
              selectedIcon: const Icon(Icons.view_agenda),
              label: l10n.navTimeline),
          NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: const Icon(Icons.bar_chart),
              label: l10n.navStats),
          NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: l10n.navSettings),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Create `lib/app/router.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/shell/placeholder_screen.dart';
import '../features/snapshot/snapshot_confirm_screen.dart';
import '../features/snapshot/snapshot_create_screen.dart';
import '../features/snapshot/snapshot_detail_screen.dart';
import '../features/timeline/timeline_screen.dart';
import '../l10n/app_localizations.dart';

final _rootKey = GlobalKey<NavigatorState>();
final _shellKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(navigatorKey: _shellKey, routes: [
            GoRoute(path: '/', builder: (c, s) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/timeline', builder: (c, s) => const TimelineScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/stats',
                builder: (c, s) =>
                    PlaceholderScreen(title: L10n.of(c).navStats)),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/settings',
                builder: (c, s) =>
                    PlaceholderScreen(title: L10n.of(c).navSettings)),
          ]),
        ],
      ),
      GoRoute(
        path: '/snapshot/create',
        parentNavigatorKey: _rootKey,
        builder: (c, s) => const SnapshotCreateScreen(),
      ),
      GoRoute(
        path: '/snapshot/confirm',
        parentNavigatorKey: _rootKey,
        builder: (c, s) =>
            SnapshotConfirmScreen(snapshotId: s.uri.queryParameters['id']!),
      ),
      GoRoute(
        path: '/snapshot/:id',
        parentNavigatorKey: _rootKey,
        builder: (c, s) =>
            SnapshotDetailScreen(id: s.pathParameters['id']!),
      ),
    ],
  );
});
```

> Deep link `pauz://snapshot/<id>` maps to `/snapshot/:id` once the URL scheme is registered natively (deferred to Phase 3 with the widget). The route already exists, so no router change is needed then.

- [ ] **Step 6: Finalize `lib/app/pauz_app.dart` import**

Fix the import line from Task 10 Step 5 to: `import 'router.dart';` (same directory). Confirm `pauz_app.dart` now compiles against `routerProvider`.

- [ ] **Step 7: Write the router smoke test**

`test/app/router_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pauz/app/router.dart';
import 'package:pauz/l10n/app_localizations.dart';

void main() {
  testWidgets('router builds shell with 4 nav destinations', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(routerProvider);

    await tester.pumpWidget(MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
    ));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);
  });
}
```

- [ ] **Step 8: Run to verify it passes**

Run: `fvm flutter test test/app/router_test.dart`
Expected: PASS (1 test).

- [ ] **Step 9: Analyze whole project + commit**

Run: `fvm flutter analyze`
Expected: no errors (screen stubs may warn about unused params — acceptable).

```bash
git add lib/app/router.dart lib/app/pauz_app.dart lib/features/ lib/shared/widgets/env_banner.dart test/app/router_test.dart
git commit -m "feat: go_router shell, 4-tab nav, placeholders and env banner"
```

---

### Task 12: Shared presentation widgets (stat card, snapshot card, primary button)

**Files:**
- Create: `lib/shared/widgets/stat_card.dart`
- Create: `lib/shared/widgets/snapshot_card.dart`
- Create: `lib/shared/widgets/primary_button.dart`
- Test: `test/shared/snapshot_card_test.dart`

**Interfaces:**
- Consumes: `AppColors` (Task 3), `Snapshot` + `SnapshotX` (Task 5/6), `DateTimeAgo` (Task 9), `L10n` (Task 4).
- Produces:
  - `class StatCard extends StatelessWidget` — `{required String label, required String value, String? delta, Color? deltaColor}`.
  - `class SnapshotCard extends StatelessWidget` — `{required Snapshot snapshot, VoidCallback? onTap}`; shows task (bold), "Next · <nextStep>" (purple label), relative time.
  - `class PrimaryButton extends StatelessWidget` — `{required String label, required VoidCallback? onPressed, Color color, IconData? icon}`; 54–56px tall, 15–16px radius, white text, soft shadow.

- [ ] **Step 1: Write the failing SnapshotCard test**

`test/shared/snapshot_card_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/shared/widgets/snapshot_card.dart';

Snapshot _snap() => Snapshot(
      id: 'a', userId: 'u', task: 'Auth token refresh logic',
      progress: null, nextStep: 'Add a mutex around refresh',
      tags: '[]', links: '[]', status: 'active',
      createdAt: DateTime.now().millisecondsSinceEpoch,
      updatedAt: 0, resumedAt: null, isSynced: false,
    );

void main() {
  testWidgets('renders task and next step', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: Scaffold(
        body: SnapshotCard(snapshot: _snap(), onTap: () => tapped = true),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Auth token refresh logic'), findsOneWidget);
    expect(find.textContaining('Add a mutex around refresh'), findsOneWidget);

    await tester.tap(find.byType(SnapshotCard));
    expect(tapped, isTrue);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/shared/snapshot_card_test.dart`
Expected: FAIL — `snapshot_card.dart` not found.

- [ ] **Step 3: Implement `lib/shared/widgets/primary_button.dart`**

```dart
import 'package:flutter/material.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? Theme.of(context).colorScheme.primary;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onPressed,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 10),
              ],
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Implement `lib/shared/widgets/stat_card.dart`**

```dart
import 'package:flutter/material.dart';

import '../../app/theme.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.delta,
    this.deltaColor,
  });

  final String label;
  final String value;
  final String? delta;
  final Color? deltaColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                  letterSpacing: -0.5)),
          if (delta != null) ...[
            const SizedBox(height: 6),
            Text(delta!,
                style: TextStyle(
                    fontSize: 11.5,
                    color: deltaColor ?? AppColors.secondaryText,
                    fontWeight: FontWeight.w500)),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Implement `lib/shared/widgets/snapshot_card.dart`**

```dart
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../data/local/database.dart';
import '../../l10n/app_localizations.dart';
import '../extensions/datetime_ext.dart';
import '../../domain/snapshot_x.dart';

class SnapshotCard extends StatelessWidget {
  const SnapshotCard({super.key, required this.snapshot, this.onTap});

  final Snapshot snapshot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border:
                Border.all(color: Colors.white.withOpacity(0.07), width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(snapshot.task,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface)),
                  ),
                  const SizedBox(width: 10),
                  Text(snapshot.createdAtDate.relativeLabel(l10n),
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.secondaryText)),
                ],
              ),
              if (snapshot.nextStep != null &&
                  snapshot.nextStep!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: '${l10n.next} · ',
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                    TextSpan(
                        text: snapshot.nextStep,
                        style: const TextStyle(
                            color: AppColors.secondaryText, fontSize: 13)),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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

- [ ] **Step 6: Run to verify it passes**

Run: `fvm flutter test test/shared/snapshot_card_test.dart`
Expected: PASS (1 test).

- [ ] **Step 7: Commit**

```bash
git add lib/shared/widgets/ test/shared/snapshot_card_test.dart
git commit -m "feat: shared StatCard, SnapshotCard and PrimaryButton widgets"
```

---

### Task 13: Home screen

**Files:**
- Modify: `lib/features/home/home_screen.dart` (replace stub)
- Test: `test/features/home_screen_test.dart`

**Interfaces:**
- Consumes: `todayStatsProvider`, `recentSnapshotsProvider` (Task 9), `StatCard`/`SnapshotCard`/`PrimaryButton` (Task 12), `L10n` (Task 4), go_router `context.push`.
- Produces: `class HomeScreen extends ConsumerWidget` — greeting + date, two stat cards (Focus today / Interrupted), "Snapshot now" CTA → `/snapshot/create`, Recent list (tap → `/snapshot/:id`). Renders an empty Recent section gracefully.

- [ ] **Step 1: Write the failing widget test**

`test/features/home_screen_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/home/home_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/app_providers.dart';

Widget _host(ProviderContainer c) => UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: HomeScreen(),
      ),
    );

void main() {
  testWidgets('shows the Snapshot now CTA and a recent snapshot', (t) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: 'a', userId: 'u1', task: 'Recent work',
      nextStep: const Value('keep going'),
      createdAt: DateTime.now().millisecondsSinceEpoch,
      updatedAt: 0));

    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      deviceUserIdProvider.overrideWithValue('u1'),
    ]);
    addTearDown(c.dispose);

    await t.pumpWidget(_host(c));
    await t.pumpAndSettle();

    expect(find.text('Snapshot now'), findsOneWidget);
    expect(find.text('Recent work'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/features/home_screen_test.dart`
Expected: FAIL — `HomeScreen` is still the empty stub (no "Snapshot now" text).

- [ ] **Step 3: Implement `lib/features/home/home_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/snapshot_providers.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/snapshot_card.dart';
import '../../shared/widgets/stat_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.of(context);
    final stats = ref.watch(todayStatsProvider);
    final recent = ref.watch(recentSnapshotsProvider);

    String hm(Duration d) => '${d.inHours}h ${d.inMinutes % 60}m';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 6, 22, 0),
          child: ListView(
            children: [
              const SizedBox(height: 6),
              Text(l10n.greetingEvening('Sam'),
                  style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                      child: StatCard(
                          label: l10n.focusToday,
                          value: hm(stats.focusTime))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: StatCard(
                          label: l10n.interrupted,
                          value: '${stats.interruptCount}×',
                          delta: l10n.allResumed)),
                ],
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: l10n.snapshotNow,
                icon: Icons.pause,
                onPressed: () => context.push('/snapshot/create'),
              ),
              const SizedBox(height: 22),
              Text(l10n.recent.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: AppColors.secondaryText)),
              const SizedBox(height: 12),
              ...recent.when(
                data: (rows) => rows
                    .map((s) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: SnapshotCard(
                            snapshot: s,
                            onTap: () => context.push('/snapshot/${s.id}'),
                          ),
                        ))
                    .toList(),
                loading: () => [const Center(child: CircularProgressIndicator())],
                error: (e, _) => [Text('$e')],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/features/home_screen_test.dart`
Expected: PASS (1 test).

- [ ] **Step 5: Commit**

```bash
git add lib/features/home/home_screen.dart test/features/home_screen_test.dart
git commit -m "feat: Home screen with stats, CTA and recent snapshots"
```

---

### Task 14: Snapshot create form, tag picker & countdown timer

**Files:**
- Create: `lib/features/snapshot/widgets/snapshot_form.dart`
- Create: `lib/features/snapshot/widgets/tag_picker.dart`
- Create: `lib/features/snapshot/widgets/countdown_timer.dart`
- Modify: `lib/features/snapshot/snapshot_create_screen.dart` (replace stub)
- Test: `test/features/snapshot/snapshot_form_test.dart`

**Interfaces:**
- Consumes: `snapshotRepositoryProvider` (Task 7), `L10n` (Task 4), `AppColors` (Task 3), go_router.
- Produces:
  - `class SnapshotForm extends StatefulWidget` — `{required void Function(SnapshotFormData) onSubmit}`; three text fields (task required, progress/nextStep optional), an embedded `TagPicker`, and a submit button disabled until `task` is non-empty.
  - `class SnapshotFormData { final String task; final String? progress; final String? nextStep; final List<String> tags; }`.
  - `class TagPicker extends StatefulWidget` — `{required List<String> selected, required ValueChanged<List<String>> onChanged}` with preset chips `['iOS','Android','Backend','Design','P1']`.
  - `class CountdownTimer extends StatefulWidget` — `{Duration duration = const Duration(seconds: 30)}`; a soft visual countdown, never blocks submission.
  - `class SnapshotCreateScreen extends ConsumerWidget` — hosts the form; on submit calls `repository.create(...)`, then `context.pushReplacement('/snapshot/confirm?id=<newId>')`.

- [ ] **Step 1: Write the failing form test**

`test/features/snapshot/snapshot_form_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';

Widget _host(void Function(SnapshotFormData) onSubmit) => MaterialApp(
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: Scaffold(body: SnapshotForm(onSubmit: onSubmit)),
    );

void main() {
  testWidgets('submit is disabled until task has text', (t) async {
    SnapshotFormData? captured;
    await t.pumpWidget(_host((d) => captured = d));
    await t.pumpAndSettle();

    await t.tap(find.text('Save snapshot'));
    await t.pumpAndSettle();
    expect(captured, isNull, reason: 'empty task must not submit');

    await t.enterText(find.byKey(const Key('field_task')), 'Refactor auth');
    await t.pumpAndSettle();
    await t.tap(find.text('Save snapshot'));
    await t.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.task, 'Refactor auth');
  });

  testWidgets('selecting a tag chip includes it in submitted data', (t) async {
    SnapshotFormData? captured;
    await t.pumpWidget(_host((d) => captured = d));
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('field_task')), 'task');
    await t.tap(find.text('Backend'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save snapshot'));
    await t.pumpAndSettle();

    expect(captured!.tags, contains('Backend'));
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/features/snapshot/snapshot_form_test.dart`
Expected: FAIL — `snapshot_form.dart` not found.

- [ ] **Step 3: Implement `lib/features/snapshot/widgets/tag_picker.dart`**

```dart
import 'package:flutter/material.dart';

import '../../../app/theme.dart';

class TagPicker extends StatelessWidget {
  const TagPicker({super.key, required this.selected, required this.onChanged});

  static const presets = ['iOS', 'Android', 'Backend', 'Design', 'P1'];

  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: presets.map((tag) {
        final isOn = selected.contains(tag);
        return ChoiceChip(
          label: Text(tag),
          selected: isOn,
          selectedColor: AppColors.primary.withOpacity(0.18),
          onSelected: (_) {
            final next = [...selected];
            isOn ? next.remove(tag) : next.add(tag);
            onChanged(next);
          },
        );
      }).toList(),
    );
  }
}
```

- [ ] **Step 4: Implement `lib/features/snapshot/widgets/countdown_timer.dart`**

```dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';

/// A gentle 30s countdown chip. Purely a signal — it never blocks saving.
class CountdownTimer extends StatefulWidget {
  const CountdownTimer({super.key, this.duration = const Duration(seconds: 30)});
  final Duration duration;

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer> {
  late int _remaining = widget.duration.inSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining <= 0) {
        t.cancel();
      } else {
        setState(() => _remaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _remaining ~/ 60;
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.4), width: 0.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.schedule, size: 13, color: AppColors.primary),
        const SizedBox(width: 6),
        Text('$m:$s',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
                fontFeatures: [FontFeature.tabularFigures()])),
      ]),
    );
  }
}
```

> Add `import 'dart:ui';` for `FontFeature`, or replace the `fontFeatures` line if the analyzer prefers `package:flutter/material.dart`'s re-export.

- [ ] **Step 5: Implement `lib/features/snapshot/widgets/snapshot_form.dart`**

```dart
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/primary_button.dart';
import 'tag_picker.dart';

class SnapshotFormData {
  const SnapshotFormData({
    required this.task,
    this.progress,
    this.nextStep,
    this.tags = const [],
  });

  final String task;
  final String? progress;
  final String? nextStep;
  final List<String> tags;
}

class SnapshotForm extends StatefulWidget {
  const SnapshotForm({super.key, required this.onSubmit});
  final void Function(SnapshotFormData) onSubmit;

  @override
  State<SnapshotForm> createState() => _SnapshotFormState();
}

class _SnapshotFormState extends State<SnapshotForm> {
  final _task = TextEditingController();
  final _progress = TextEditingController();
  final _nextStep = TextEditingController();
  List<String> _tags = [];

  @override
  void initState() {
    super.initState();
    _task.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _task.dispose();
    _progress.dispose();
    _nextStep.dispose();
    super.dispose();
  }

  bool get _canSubmit => _task.text.trim().isNotEmpty;

  void _submit() {
    if (!_canSubmit) return;
    widget.onSubmit(SnapshotFormData(
      task: _task.text.trim(),
      progress: _progress.text.trim().isEmpty ? null : _progress.text.trim(),
      nextStep: _nextStep.text.trim().isEmpty ? null : _nextStep.text.trim(),
      tags: _tags,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(l10n.fieldTask, _task, const Key('field_task'), maxLines: 1),
        const SizedBox(height: 16),
        _field(l10n.fieldProgress, _progress, const Key('field_progress')),
        const SizedBox(height: 16),
        _field(l10n.fieldNextStep, _nextStep, const Key('field_next')),
        const SizedBox(height: 20),
        TagPicker(selected: _tags, onChanged: (t) => setState(() => _tags = t)),
        const SizedBox(height: 24),
        PrimaryButton(
          label: l10n.saveSnapshot,
          onPressed: _canSubmit ? _submit : null,
        ),
      ],
    );
  }

  Widget _field(String label, TextEditingController c, Key key,
      {int maxLines = 3}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.secondaryText)),
        const SizedBox(height: 8),
        TextField(
          key: key,
          controller: c,
          maxLines: maxLines,
          minLines: 1,
          decoration: InputDecoration(
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                  color: Colors.white.withOpacity(0.1), width: 0.5),
            ),
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 6: Implement `lib/features/snapshot/snapshot_create_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/app_providers.dart';
import 'widgets/countdown_timer.dart';
import 'widgets/snapshot_form.dart';

class SnapshotCreateScreen extends ConsumerWidget {
  const SnapshotCreateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => context.pop(),
          child: Text(l10n.cancel),
        ),
        leadingWidth: 88,
        title: Text(l10n.newSnapshot),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 16),
            child: Center(child: CountdownTimer()),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.captureContext,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF88877F))),
              const SizedBox(height: 20),
              SnapshotForm(onSubmit: (data) async {
                final repo = ref.read(snapshotRepositoryProvider);
                final snap = await repo.create(
                  task: data.task,
                  progress: data.progress,
                  nextStep: data.nextStep,
                  tags: data.tags,
                );
                if (context.mounted) {
                  context.pushReplacement('/snapshot/confirm?id=${snap.id}');
                }
              }),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 7: Run to verify the form test passes**

Run: `fvm flutter test test/features/snapshot/snapshot_form_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 8: Commit**

```bash
git add lib/features/snapshot/ test/features/snapshot/snapshot_form_test.dart
git commit -m "feat: snapshot create screen, form, tag picker and countdown"
```

---

### Task 15: Confirm screen

**Files:**
- Modify: `lib/features/snapshot/snapshot_confirm_screen.dart` (replace stub)
- Test: `test/features/snapshot/confirm_screen_test.dart`

**Interfaces:**
- Consumes: `databaseProvider`/`deviceUserIdProvider` (to load the saved snapshot by id), `AppDatabase.getSnapshot`, `L10n`, `AppColors`, `PrimaryButton`, go_router.
- Produces: `class SnapshotConfirmScreen extends ConsumerWidget` — `{required String snapshotId}`; success check icon, recap of the three fields, widget hint, "Done" → `context.go('/')`.

- [ ] **Step 1: Write the failing test**

`test/features/snapshot/confirm_screen_test.dart`:

```dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/snapshot_confirm_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/app_providers.dart';

void main() {
  testWidgets('renders the recap of a saved snapshot', (t) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: 's1', userId: 'u1', task: 'Refactor auth',
      progress: const Value('got to 200'),
      nextStep: const Value('add a mutex'),
      createdAt: 1, updatedAt: 1));

    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      deviceUserIdProvider.overrideWithValue('u1'),
    ]);
    addTearDown(c.dispose);

    await t.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: SnapshotConfirmScreen(snapshotId: 's1'),
      ),
    ));
    await t.pumpAndSettle();

    expect(find.text('Snapshot saved'), findsOneWidget);
    expect(find.text('Refactor auth'), findsOneWidget);
    expect(find.text('add a mutex'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/features/snapshot/confirm_screen_test.dart`
Expected: FAIL — stub renders nothing.

- [ ] **Step 3: Implement `lib/features/snapshot/snapshot_confirm_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../data/local/database.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/primary_button.dart';

class SnapshotConfirmScreen extends ConsumerWidget {
  const SnapshotConfirmScreen({super.key, required this.snapshotId});
  final String snapshotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.of(context);
    final db = ref.watch(databaseProvider);

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<Snapshot?>(
          future: db.getSnapshot(snapshotId),
          builder: (context, snap) {
            final s = snap.data;
            if (s == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        Center(
                          child: CircleAvatar(
                            radius: 38,
                            backgroundColor: AppColors.success.withOpacity(0.15),
                            child: const CircleAvatar(
                              radius: 27,
                              backgroundColor: AppColors.success,
                              child: Icon(Icons.check, color: Colors.white, size: 28),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Center(
                          child: Text(l10n.snapshotSaved,
                              style: const TextStyle(
                                  fontSize: 23, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(l10n.snapshotSavedBody,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 14, color: AppColors.secondaryText)),
                        ),
                        const SizedBox(height: 30),
                        _recap(context, l10n.recapTask, s.task, bold: true),
                        if (s.progress != null && s.progress!.isNotEmpty)
                          _recap(context, l10n.recapGotTo, s.progress!),
                        if (s.nextStep != null && s.nextStep!.isNotEmpty)
                          _recap(context, l10n.recapNextStep, s.nextStep!,
                              accent: true),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                                color: AppColors.primary.withOpacity(0.22),
                                width: 0.5),
                          ),
                          child: Row(children: [
                            const Icon(Icons.lock_outline,
                                color: AppColors.primary, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Text(l10n.widgetHint,
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.secondaryText))),
                          ]),
                        ),
                      ],
                    ),
                  ),
                  PrimaryButton(label: l10n.done, onPressed: () => context.go('/')),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _recap(BuildContext context, String label, String value,
      {bool bold = false, bool accent = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: accent ? AppColors.success : AppColors.secondaryText)),
          const SizedBox(height: 5),
          Text(value,
              style: TextStyle(
                  fontSize: bold || accent ? 15 : 14,
                  fontWeight:
                      bold || accent ? FontWeight.w600 : FontWeight.w400,
                  height: 1.5)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/features/snapshot/confirm_screen_test.dart`
Expected: PASS (1 test).

- [ ] **Step 5: Commit**

```bash
git add lib/features/snapshot/snapshot_confirm_screen.dart test/features/snapshot/confirm_screen_test.dart
git commit -m "feat: snapshot confirm screen with recap and widget hint"
```

---

### Task 16: Resume / detail screen

**Files:**
- Modify: `lib/features/snapshot/snapshot_detail_screen.dart` (replace stub)
- Test: `test/features/snapshot/detail_screen_test.dart`

**Interfaces:**
- Consumes: `databaseProvider`, `snapshotRepositoryProvider`, `AppDatabase.getSnapshot`, `SnapshotX`, `DateTimeAgo`, `L10n`, `AppColors`, `PrimaryButton` (success color), go_router.
- Produces: `class SnapshotDetailScreen extends ConsumerWidget` — `{required String id}`; large bold task title, "Paused N min ago", "Where you left off" (progress, muted), a green "Next step" hero card, and a "Start working" button (success color) that calls `repository.markResumed(id)` then `context.go('/')`.

- [ ] **Step 1: Write the failing test**

`test/features/snapshot/detail_screen_test.dart`:

```dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/snapshot_detail_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/app_providers.dart';

void main() {
  testWidgets('shows next step hero and marks resumed on Start working',
      (t) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertSnapshot(SnapshotsCompanion.insert(
      id: 's1', userId: 'u1', task: 'Refactor auth',
      progress: const Value('returns 200'),
      nextStep: const Value('Add a mutex around refresh'),
      createdAt: DateTime.now().millisecondsSinceEpoch, updatedAt: 1));

    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      deviceUserIdProvider.overrideWithValue('u1'),
    ]);
    addTearDown(c.dispose);

    await t.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: SnapshotDetailScreen(id: 's1'),
      ),
    ));
    await t.pumpAndSettle();

    expect(find.text('Add a mutex around refresh'), findsOneWidget);
    expect(find.text('Start working'), findsOneWidget);

    await t.tap(find.text('Start working'));
    await t.pump();

    final stored = await db.getSnapshot('s1');
    expect(stored!.status, 'resumed');
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/features/snapshot/detail_screen_test.dart`
Expected: FAIL — stub renders nothing.

- [ ] **Step 3: Implement `lib/features/snapshot/snapshot_detail_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../data/local/database.dart';
import '../../domain/snapshot_x.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../../shared/extensions/datetime_ext.dart';
import '../../shared/widgets/primary_button.dart';

class SnapshotDetailScreen extends ConsumerWidget {
  const SnapshotDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.of(context);
    final db = ref.watch(databaseProvider);

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: FutureBuilder<Snapshot?>(
          future: db.getSnapshot(id),
          builder: (context, snap) {
            final s = snap.data;
            if (s == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        Text(s.task,
                            style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                letterSpacing: -0.5)),
                        const SizedBox(height: 12),
                        Row(children: [
                          const Icon(Icons.schedule,
                              size: 14, color: AppColors.secondaryText),
                          const SizedBox(width: 6),
                          Text(
                            l10n.pausedAgo(s.createdAtDate.relativeLabel(l10n)),
                            style: const TextStyle(
                                fontSize: 13.5, color: AppColors.secondaryText),
                          ),
                        ]),
                        if (s.progress != null && s.progress!.isNotEmpty) ...[
                          const SizedBox(height: 30),
                          Text(l10n.whereYouLeftOff.toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                  color: AppColors.secondaryText)),
                          const SizedBox(height: 8),
                          Text(s.progress!,
                              style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.55,
                                  color: AppColors.secondaryText)),
                        ],
                        if (s.nextStep != null && s.nextStep!.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          _nextStepHero(l10n, s.nextStep!),
                        ],
                      ],
                    ),
                  ),
                  PrimaryButton(
                    label: l10n.startWorking,
                    color: AppColors.success,
                    icon: Icons.play_arrow,
                    onPressed: () async {
                      await ref
                          .read(snapshotRepositoryProvider)
                          .markResumed(id);
                      if (context.mounted) context.go('/');
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _nextStepHero(L10n l10n, String text) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success.withOpacity(0.35), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.recapNextStep.toUpperCase(),
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppColors.success)),
          const SizedBox(height: 10),
          Text(text,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  letterSpacing: -0.2)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/features/snapshot/detail_screen_test.dart`
Expected: PASS (1 test).

- [ ] **Step 5: Commit**

```bash
git add lib/features/snapshot/snapshot_detail_screen.dart test/features/snapshot/detail_screen_test.dart
git commit -m "feat: resume/detail screen with next-step hero and resume action"
```

---

### Task 17: Timeline screen (group by date, tag filter)

**Files:**
- Modify: `lib/features/timeline/timeline_screen.dart` (replace stub)
- Create: `lib/features/timeline/timeline_grouping.dart` (pure grouping logic)
- Test: `test/features/timeline/timeline_grouping_test.dart`
- Test: `test/features/timeline/timeline_screen_test.dart`

**Interfaces:**
- Consumes: `allSnapshotsProvider` (Task 9), `SnapshotCard` (Task 12), `SnapshotX` (Task 6), `L10n`, go_router.
- Produces:
  - `List<TimelineSection> groupByDay(List<Snapshot> snapshots, {required DateTime now})` and `class TimelineSection { final String dayKey; final List<Snapshot> items; }` where `dayKey` is one of `today` / `yesterday` / an ISO date string (the screen maps the first two to localized labels).
  - `class TimelineScreen extends ConsumerWidget` — sectioned list, optional tag filter chips, empty state.

- [ ] **Step 1: Write the failing grouping test**

`test/features/timeline/timeline_grouping_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/timeline/timeline_grouping.dart';

Snapshot _snap(String id, DateTime created) => Snapshot(
      id: id, userId: 'u', task: id, tags: '[]', links: '[]',
      status: 'active', createdAt: created.millisecondsSinceEpoch,
      updatedAt: 0, resumedAt: null, isSynced: false,
    );

void main() {
  final now = DateTime(2026, 6, 20, 18, 0);

  test('groups snapshots into today / yesterday / older sections', () {
    final sections = groupByDay([
      _snap('a', DateTime(2026, 6, 20, 9)),
      _snap('b', DateTime(2026, 6, 20, 11)),
      _snap('c', DateTime(2026, 6, 19, 15)),
      _snap('d', DateTime(2026, 6, 10, 8)),
    ], now: now);

    expect(sections.first.dayKey, 'today');
    expect(sections.first.items.map((s) => s.id), ['b', 'a']); // newest first
    expect(sections[1].dayKey, 'yesterday');
    expect(sections[2].dayKey, '2026-06-10');
  });

  test('empty input yields no sections', () {
    expect(groupByDay([], now: now), isEmpty);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/features/timeline/timeline_grouping_test.dart`
Expected: FAIL — `timeline_grouping.dart` not found.

- [ ] **Step 3: Implement `lib/features/timeline/timeline_grouping.dart`**

```dart
import '../../data/local/database.dart';
import '../../domain/snapshot_x.dart';

class TimelineSection {
  const TimelineSection({required this.dayKey, required this.items});
  final String dayKey; // 'today' | 'yesterday' | 'YYYY-MM-DD'
  final List<Snapshot> items;
}

List<TimelineSection> groupByDay(List<Snapshot> snapshots,
    {required DateTime now}) {
  final sorted = [...snapshots]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // newest first

  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));

  String keyFor(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return 'today';
    if (day == yesterday) return 'yesterday';
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  final order = <String>[];
  final map = <String, List<Snapshot>>{};
  for (final s in sorted) {
    final key = keyFor(s.createdAtDate);
    if (!map.containsKey(key)) {
      map[key] = [];
      order.add(key);
    }
    map[key]!.add(s);
  }

  return order
      .map((k) => TimelineSection(dayKey: k, items: map[k]!))
      .toList();
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/features/timeline/timeline_grouping_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Implement `lib/features/timeline/timeline_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/snapshot_providers.dart';
import '../../shared/widgets/snapshot_card.dart';
import 'timeline_grouping.dart';

class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.of(context);
    final snapshots = ref.watch(allSnapshotsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.timelineTitle)),
      body: SafeArea(
        child: snapshots.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (rows) {
            if (rows.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.emptyTimelineTitle,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(l10n.emptyTimelineBody,
                        style: const TextStyle(color: AppColors.secondaryText)),
                  ],
                ),
              );
            }
            final sections = groupByDay(rows, now: DateTime.now());
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              itemCount: sections.length,
              itemBuilder: (context, i) {
                final section = sections[i];
                final label = switch (section.dayKey) {
                  'today' => l10n.today,
                  'yesterday' => l10n.yesterday,
                  _ => section.dayKey,
                };
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 10),
                      child: Text(label.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.0,
                              color: AppColors.secondaryText)),
                    ),
                    ...section.items.map((s) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: SnapshotCard(
                            snapshot: s,
                            onTap: () => context.push('/snapshot/${s.id}'),
                          ),
                        )),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
```

- [ ] **Step 6: Write the timeline screen widget test**

`test/features/timeline/timeline_screen_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/timeline/timeline_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/app_providers.dart';

void main() {
  testWidgets('empty timeline shows the empty state', (t) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      deviceUserIdProvider.overrideWithValue('u1'),
    ]);
    addTearDown(c.dispose);

    await t.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: TimelineScreen(),
      ),
    ));
    await t.pumpAndSettle();

    expect(find.text('No snapshots yet'), findsOneWidget);
  });
}
```

- [ ] **Step 7: Run both timeline tests**

Run: `fvm flutter test test/features/timeline/`
Expected: PASS (grouping 2 + screen 1 = 3 tests).

- [ ] **Step 8: Commit**

```bash
git add lib/features/timeline/ test/features/timeline/
git commit -m "feat: timeline screen with date grouping and empty state"
```

---

### Task 18: End-to-end wiring, env banner integration & full verification

**Files:**
- Modify: `lib/app/pauz_app.dart` (wrap router output in `EnvBanner` via `builder`)
- Test: `integration_test/core_loop_test.dart`
- Modify: `pubspec.yaml` (add `integration_test` dev dependency)

**Interfaces:**
- Consumes: everything built above.
- Produces: a verified create→confirm→resume happy path and a clean `flutter analyze` / `flutter test` run across the whole project.

- [ ] **Step 1: Add `integration_test` dependency**

In `pubspec.yaml` `dev_dependencies`, add:

```yaml
  integration_test:
    sdk: flutter
```

Run: `fvm flutter pub get`

- [ ] **Step 2: Wrap the app in the env banner**

In `lib/app/pauz_app.dart`, add a `builder` to `MaterialApp.router` so the banner overlays every route:

```dart
      routerConfig: router,
      builder: (context, child) => EnvBanner(child: child ?? const SizedBox()),
```

Add `import '../shared/widgets/env_banner.dart';` at the top.

- [ ] **Step 3: Write the end-to-end integration test**

`integration_test/core_loop_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pauz/app/router.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/app_providers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('create -> confirm -> resume happy path', (t) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      deviceUserIdProvider.overrideWithValue('u1'),
    ]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);

    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
      ),
    ));
    await t.pumpAndSettle();

    // Home -> Create
    await t.tap(find.text('Snapshot now'));
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('field_task')), 'Refactor auth');
    await t.enterText(find.byKey(const Key('field_next')), 'Add a mutex');
    await t.tap(find.text('Save snapshot'));
    await t.pumpAndSettle();

    // Confirm
    expect(find.text('Snapshot saved'), findsOneWidget);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();

    // Home now shows the new snapshot; open it
    await t.tap(find.text('Refactor auth'));
    await t.pumpAndSettle();

    // Resume
    expect(find.text('Add a mutex'), findsOneWidget);
    await t.tap(find.text('Start working'));
    await t.pumpAndSettle();

    final rows = await db.watchAllSnapshots('u1').first;
    expect(rows.single.status, 'resumed');
  });
}
```

- [ ] **Step 4: Run the integration test**

Run: `fvm flutter test integration_test/core_loop_test.dart`
Expected: PASS (1 test). (Runs headless via the flutter_test harness; no device needed.)

- [ ] **Step 5: Full project verification**

Run: `fvm dart run build_runner build --delete-conflicting-outputs && fvm flutter analyze && fvm flutter test`
Expected: codegen succeeds; `analyze` reports **no errors**; **all tests pass**. Capture the final test summary line (e.g. "All tests passed!").

- [ ] **Step 6: Manual smoke run on the dev flavor**

Run: `fvm flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=env/dev.json`
Expected: app boots to Home with the orange **DEV** banner, you can create a snapshot, see the confirm screen, return Home, open the snapshot, and tap "Start working". Toggle device dark/light mode and confirm both render. Stop with `q`.

- [ ] **Step 7: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/app/pauz_app.dart integration_test/
git commit -m "test: end-to-end core loop + env banner integration"
```

---

## Phase 1 Definition of Done

- [ ] App launches on all three flavors with correct names (Pauz Dev / Pauz QC / Pauz) and non-prod env banner.
- [ ] Create → Confirm → Home → Detail → Resume works fully offline (no network calls anywhere in this phase).
- [ ] Snapshots persist across app restarts (Drift on disk) and stream reactively into Home + Timeline.
- [ ] Today's focus time and interrupt count compute correctly, including the 4h-gap and other-day exclusions.
- [ ] Every visible string comes from `app_en.arb` / `app_vi.arb`; switching locale to `vi` (via `localeProvider`) re-renders the UI.
- [ ] Light and dark themes both render every screen correctly.
- [ ] `fvm flutter analyze` is clean; `fvm flutter test` and the integration test all pass.

## Hand-off to Phase 2

Phase 2 (Cloud & Auth) will: introduce Supabase + Google/Apple OAuth, replace `deviceUserIdProvider` with the authenticated user id (migrating existing local snapshots to the real `user_id`), build the `SyncEngine` that drains the already-present `SyncQueue` table, and have `SnapshotRepository` enqueue sync operations on every write. The `isSynced` column and `SyncQueue` table created here exist precisely so Phase 2 is additive, not a rewrite.

---

## Self-Review

**1. Spec coverage (Week 1 build plan + design screens):**
- Day 1 — flavors, Env, entry points, go_router, theme → Tasks 2, 3, 11 ✅
- Day 2 — i18n, Drift schema + codegen, Riverpod → Tasks 4, 5, 9 ✅
- Day 3 — create screen, 30s timer, tag picker → Task 14 ✅
- Day 4 — Home (stat cards, recent, CTA) → Tasks 12, 13 ✅
- Day 5 — Confirm + Detail/Resume, `resumed_at` tracking → Tasks 15, 16 ✅
- Day 6 — Timeline grouped by date, tag filter scaffold → Task 17 ✅ (tag *filter UI* deferred to Phase 3 polish per build plan Day 6/20; grouping + chips groundwork present)
- Day 7 — polish, local test, no-hardcoded-string check → Task 18 + Definition of Done ✅
- Design screens Home / Create / Confirm / Resume → Tasks 13–16 ✅. Auth + Lock-screen widget screens are intentionally Phase 2/3 (build plan Weeks 2–3); noted in hand-off.

**2. Placeholder scan:** No "TBD"/"add error handling"/"similar to Task N" left. Two spots explicitly flag a code line to delete (`..noSuchMethod` in Task 3, and the `import '../router.dart'` correction in Task 10) with the exact replacement given — these are deliberate inline corrections, not placeholders.

**3. Type consistency:** `AppDatabase` (not `Database`) used throughout; row class `Snapshot`, companion `SnapshotsCompanion`. `SnapshotRepository.create(...)`/`markResumed(...)`, `TodayStats.compute(..., {required DateTime now})`, `groupByDay(..., {required DateTime now})`, provider names `databaseProvider`/`deviceUserIdProvider`/`snapshotRepositoryProvider`/`recentSnapshotsProvider`/`allSnapshotsProvider`/`todayStatsProvider`/`localeProvider`/`routerProvider` are referenced identically everywhere. `L10n` class + `L10nEn`/`L10nVi` flagged as "verify against generated names" in Task 4.

**Known ordering note:** Task 10 (`PauzApp` wiring `MaterialApp.router`) references `routerProvider` from Task 11. The plan instructs implementing Task 11's router before finalizing `pauz_app.dart`, and commits `pauz_app.dart` in Task 11. If running subagent-per-task strictly in order, the agent for Task 10 commits only `locale_provider.dart`; Task 11 completes the app wiring. This is called out in Task 10's Step 6 and Task 11's Step 6.
