# Phase 6 — Android Home-Screen Widget (Design)

_Date: 2026-06-22_

## Goal & scope

Mirror the existing iOS widget on Android: a resizable **home-screen widget** that
shows the most recent **active** snapshot (`task` + `nextStep`) and deep-links into
that snapshot's resume screen (`/snapshot/{id}`) when tapped. When no snapshot is
active, the widget shows a static "Pauz / No active context" placeholder with no
deep link. The widget is always on — no Settings toggle. Behavior contract is
identical to iOS. Rendered natively with **Glance (Jetpack Compose)**, matching the
post-MVP roadmap wording (`docs/core/10-roadmap.md`).

**Out of scope:**
- Lock-screen widget — modern Android (API 21+) dropped lock-screen widgets, so the
  iOS `accessoryRectangular` variant has no Android counterpart.
- Widget configuration UI / sizes beyond Glance defaults.
- Any new Dart business logic — the existing platform-agnostic Dart layer is reused.
- Monetization, CI/CD, store submission (separate phases).

## Background — current state

The iOS widget (Phase 3D, `docs/superpowers/specs/2026-06-21-phase3d-ios-widget-design.md`)
was built on a clean, platform-agnostic Dart layer:

- `lib/features/widget/current_context.dart` — `currentActiveSnapshot(List<Snapshot>)`
  selector + `widgetRouteForUri(Uri)` deep-link parser.
- `lib/services/widget_gateway.dart` — `WidgetGateway` interface + `FakeWidgetGateway`.
- `lib/services/home_widget_gateway.dart` — `HomeWidgetGateway` wrapping the
  `home_widget` package.
- `lib/services/widget_sync_service.dart` — `WidgetSyncService` with id-change dedup.
- `widgetGatewayProvider` / `widgetSyncControllerProvider` in `lib/providers/providers.dart`,
  watched eagerly in `lib/bootstrap.dart`.

Android-relevant facts confirmed in the codebase:

- `applicationId = "com.sonhoang.pauz"` with flavor suffixes `.dev` / `.qc` / (none for
  prod) → packages `com.sonhoang.pauz.dev`, `com.sonhoang.pauz.qc`, `com.sonhoang.pauz`.
- Toolchain: Kotlin **2.3.20**, AGP **9.0.1**, JVM 17 — supports Glance + the built-in
  Compose compiler plugin.
- `AndroidManifest.xml` registers `pauz://login-callback` on `MainActivity`. Widget
  taps do **not** need a `pauz://snapshot` VIEW filter — see deep-link mechanism below.
- `MainActivity` uses `launchMode="singleTop"`.
- `home_widget: ^0.9.3` is already a dependency; `share_plus` and others are present.

## Architecture & reuse

The Dart side is already platform-agnostic and is reused **unchanged** except for one
line:

- **No change:** `currentActiveSnapshot`, `widgetRouteForUri`, `WidgetGateway`,
  `WidgetSyncService`, `widgetSyncControllerProvider`. The `home_widget` `widgetClicked`
  stream and `initiallyLaunchedFromHomeWidget` already work cross-platform, so tap
  routing via `go_router` needs no change.
- **One change** in `HomeWidgetGateway.setData`: it currently calls
  `HomeWidget.updateWidget(iOSName: 'PauzWidget')`. Add `androidName: 'PauzWidgetReceiver'`
  so the same write also refreshes the Android widget. The same three keys
  (`task`, `nextStep`, `snapshotId`) are written to `home_widget`'s Android
  `SharedPreferences`, which the Glance widget reads.

That is the entire Flutter-side delta. Everything else is native Android + manifest /
Gradle configuration.

### Flavor isolation

No extra work. The App Group concept is iOS-only; on Android `home_widget` stores data
in the app's own `SharedPreferences`, and because each flavor is a distinct package the
data is isolated automatically. `Env.appGroupId` remains iOS-only and unused on Android.

## Native Android (Glance) implementation

All under `android/app/src/main` unless noted.

1. **Gradle (`android/app/build.gradle.kts`):** add Glance dependencies
   (`androidx.glance:glance-appwidget`, plus the runtime artifacts `home_widget`'s Glance
   path needs), enable `buildFeatures { compose = true }`, and apply the Compose compiler
   plugin (`org.jetbrains.kotlin.plugin.compose`, available with Kotlin 2.3.20). Pin Glance
   and Compose-compiler versions known to resolve against Kotlin 2.3.20 / AGP 9.0.1 and
   record the chosen versions.

2. **`PauzGlanceWidget.kt`** — a `GlanceAppWidget` that reads `task` / `nextStep` /
   `snapshotId` from `home_widget`'s prefs (via `HomeWidgetGlanceState.preferences` /
   `currentState`) and renders: a "NOW" label, the task (bold), and `nextStep`. Tapping
   uses home_widget's `actionStartActivity<MainActivity>(context, Uri.parse("pauz://snapshot/{id}"))`.
   Empty state (no active snapshot) → "Pauz / No active context" with no click action.

3. **`PauzWidgetReceiver.kt`** — a `HomeWidgetGlanceWidgetReceiver<PauzGlanceWidget>`
   subclass. Its class name must match the `androidName` passed from Dart
   (`PauzWidgetReceiver`). Registered in `AndroidManifest.xml` as a `<receiver>` with an
   `APPWIDGET_UPDATE` intent-filter and `appwidget-provider` meta-data.

4. **Manifest & resources:**
   - `res/xml/pauz_widget_info.xml` — `AppWidgetProviderInfo` (min size, resizable,
     `android:initialLayout="@layout/glance_default_loading_layout"` — shipped by the
     Glance library, so no custom layout needed).
   - **Deep-link mechanism:** widget taps use home_widget's `actionStartActivity`, which
     fires an *explicit* intent at `MainActivity` with action
     `es.antonborri.home_widget.action.LAUNCH` and the `pauz://snapshot/{id}` URI as intent
     data. Explicit intents need no scheme/host filter. The only manifest addition is an
     `<intent-filter>` on `MainActivity` for the `LAUNCH` action, so home_widget's plugin
     receives the intent and emits the URI to the existing `widgetClicked` /
     `initiallyLaunchedFromHomeWidget` listeners (which feed `widgetRouteForUri`).
   - `HomeWidgetBackgroundReceiver` registration is **not** needed (no background-callback
     taps in this design).

## Testing & verification

Native widget UI cannot be exercised by `flutter test`, mirroring the iOS plan.

- **Dart:** no new logic → no new unit tests. Existing
  `test/features/widget/current_context_test.dart` and
  `test/services/widget_sync_service_test.dart` continue to cover the selector, parser, and
  dedup. CI gate stays green: `dart format`, `flutter analyze`, `flutter test`.
- **Gradle build:** `./gradlew :app:assembleDevDebug` compiles (proves Glance/Compose
  deps and Kotlin sources build).
- **Manual checklist** (dev flavor on Android emulator/device):
  - Create a snapshot → add the Pauz home-screen widget → shows `task` + `nextStep`.
  - Tap the widget → app opens to `/snapshot/{id}` (test warm **and** cold start).
  - Resume it, create a newer one → widget updates to the newest active after foregrounding.
  - Resume the only active snapshot → widget shows the placeholder; tapping just opens the app.
  - Flavor isolation: dev widget data is absent in a prod build.

## Risks & notes

- **Compose compiler / Glance version drift** vs. pinned Kotlin/AGP — choose versions
  known to resolve and report them (mirrors the iOS plan's `home_widget` version handling).
- **home_widget Glance API** must match the installed `home_widget` 0.9.3
  (`HomeWidgetGlanceWidgetReceiver`, `HomeWidgetGlanceState`); verify against the package
  source during implementation.
- **Tap delivery** relies on `MainActivity` `launchMode=singleTop` + the new `LAUNCH`
  action intent-filter; confirm the URI arrives in both warm (`widgetClicked`) and cold
  (`initiallyLaunchedFromHomeWidget`) paths.
- **minSdk:** Glance requires `minSdk ≥ 23`; the Flutter default may be lower, so the
  Gradle change must raise it where needed.

## Branch & integration

- Branch `feature/phase-6-android-widget` off `develop`; final PR targets `develop`,
  matching the established flow.
- Global constraints (from prior phases): no co-author trailer in commits; all artifacts
  in English; `dart format` + `flutter analyze` clean before each commit.
