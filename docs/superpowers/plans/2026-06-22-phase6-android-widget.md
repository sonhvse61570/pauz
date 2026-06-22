# Phase 6 — Android Home-Screen Widget Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add an Android home-screen widget (Glance/Jetpack Compose) that shows the most recent active snapshot (`task` + `nextStep`) and deep-links into its resume screen when tapped — mirroring the existing iOS widget.

**Architecture:** The platform-agnostic Dart layer (`currentActiveSnapshot` selector, `widgetRouteForUri` parser, `WidgetGateway`, `WidgetSyncService`, providers) is reused unchanged except for one line: `HomeWidgetGateway.setData` gains `androidName: 'PauzWidgetReceiver'`. The native side is a Glance `GlanceAppWidget` + a `HomeWidgetGlanceWidgetReceiver` that read `home_widget`'s `SharedPreferences`. Widget taps fire an explicit `actionStartActivity` intent (action `es.antonborri.home_widget.action.LAUNCH`) carrying `pauz://snapshot/{id}`, which `home_widget` delivers to the existing `widgetClicked` / `initiallyLaunchedFromHomeWidget` listeners.

**Tech Stack:** Flutter 3.44.2, Riverpod, `home_widget` 0.9.3, Kotlin 2.3.20, AGP 9.0.1, Jetpack Glance (`androidx.glance:glance-appwidget`), Jetpack Compose compiler plugin.

## Global Constraints

- Flutter **3.44.2** (`.fvmrc`). Run all Flutter/Dart commands through `fvm` (e.g. `fvm flutter test`, `fvm dart format .`).
- All artifacts (code, comments, commit messages, docs) in English. This phase adds **no** user-facing Flutter strings; native placeholder text is the literal app name "Pauz" / "No active context".
- **No co-author trailer** in any git commit.
- Android only. iOS widget is already shipped and must keep working (the Dart change is additive).
- Widget content = the most recent **active** snapshot (`status == 'active'`, max `createdAt`): `task` + `nextStep`. No active snapshot → static "Pauz / No active context" placeholder, no deep link.
- Always on; no Settings toggle.
- Flavor isolation is automatic (per-package `SharedPreferences`); `Env.appGroupId` stays iOS-only.
- Receiver class name **must** be `PauzWidgetReceiver` to match the Dart `androidName`.
- Toolchain facts: `applicationId = com.sonhoang.pauz` (+ `.dev`/`.qc` suffixes), Kotlin **2.3.20**, AGP **9.0.1**, JVM 17, Gradle 9.1.0. Glance requires **minSdk ≥ 23**.
- CI gate (keep green): `fvm dart format --output=none --set-exit-if-changed .`, `fvm flutter analyze --fatal-infos`, `fvm flutter test`.
- Branch `feature/phase-6-android-widget` (already created off `develop`); final PR targets `develop`.

---

## File Structure

| File | Responsibility | Task |
|---|---|---|
| `lib/services/home_widget_gateway.dart` | Add `androidName` so the same write refreshes the Android widget | 1 |
| `android/settings.gradle.kts` | Declare the Compose compiler plugin version | 2 |
| `android/app/build.gradle.kts` | Apply Compose plugin, enable compose buildFeature, add Glance dep, raise minSdk to ≥23 | 2 |
| `android/app/src/main/kotlin/com/sonhoang/pauz/glance/PauzGlanceWidget.kt` | Glance UI: read prefs, render task/nextStep, tap → deep link | 3 |
| `android/app/src/main/kotlin/com/sonhoang/pauz/glance/PauzWidgetReceiver.kt` | `HomeWidgetGlanceWidgetReceiver` binding the widget | 3 |
| `android/app/src/main/res/xml/pauz_widget_info.xml` | `AppWidgetProviderInfo` (size, resizable, loading layout) | 4 |
| `android/app/src/main/AndroidManifest.xml` | Register the receiver + add the `LAUNCH` action filter to `MainActivity` | 4 |

---

### Task 1: Dart — refresh the Android widget from `HomeWidgetGateway`

**Files:**
- Modify: `lib/services/home_widget_gateway.dart:37`

**Interfaces:**
- Consumes: `HomeWidget.updateWidget` (existing call).
- Produces: no signature change — `setData` now also names the Android receiver `'PauzWidgetReceiver'`.

> No unit test: `HomeWidgetGateway` wraps the static `home_widget` plugin and is not unit-tested (mirrors the iOS plan, where the real gateway is verified by analyze + the full suite). The pure selector/parser and `WidgetSyncService` already have coverage and are unchanged.

- [ ] **Step 1: Add `androidName` to the update call**

In `lib/services/home_widget_gateway.dart`, change the final line of `setData` from:

```dart
    await HomeWidget.updateWidget(iOSName: _iOSWidgetName);
```

to:

```dart
    await HomeWidget.updateWidget(
      iOSName: _iOSWidgetName,
      androidName: _androidWidgetName,
    );
```

Then add the constant next to `_iOSWidgetName` (after line 13, `static const _iOSWidgetName = 'PauzWidget';`):

```dart
  static const _androidWidgetName = 'PauzWidgetReceiver';
```

- [ ] **Step 2: Format, analyze, run the full suite**

Run: `fvm dart format . && fvm flutter analyze --fatal-infos && fvm flutter test`
Expected: format clean; "No issues found!"; all tests pass (no regressions — the change is additive and the existing `widget_sync_service_test.dart` / `current_context_test.dart` stay green).

- [ ] **Step 3: Commit**

```bash
git add lib/services/home_widget_gateway.dart
git commit -m "feat(phase6): refresh android widget from HomeWidgetGateway"
```

---

### Task 2: Gradle — enable Glance / Compose

**Files:**
- Modify: `android/settings.gradle.kts`
- Modify: `android/app/build.gradle.kts`

**Interfaces:**
- Produces: `androidx.glance:glance-appwidget` on the app classpath; Compose compilation enabled; `minSdk ≥ 23`. Consumed by Task 3's Kotlin.

- [ ] **Step 1: Declare the Compose compiler plugin version**

In `android/settings.gradle.kts`, inside the top-level `plugins { ... }` block (after the `org.jetbrains.kotlin.android` line), add:

```kotlin
    id("org.jetbrains.kotlin.plugin.compose") version "2.3.20" apply false
```

(The version must equal the Kotlin version, `2.3.20`.)

- [ ] **Step 2: Apply the Compose plugin in the app module**

In `android/app/build.gradle.kts`, inside the top `plugins { ... }` block, add the Compose plugin line after `id("com.android.application")`:

```kotlin
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}
```

- [ ] **Step 3: Enable the compose build feature**

In `android/app/build.gradle.kts`, change the existing `buildFeatures` block (currently `resValues = true`) to also enable compose:

```kotlin
    buildFeatures {
        resValues = true
        compose = true
    }
```

(With Kotlin 2.3.20 the Compose compiler is supplied by the `org.jetbrains.kotlin.plugin.compose` plugin — no `composeOptions { kotlinCompilerExtensionVersion = ... }` block is needed.)

- [ ] **Step 4: Raise minSdk for Glance**

In `android/app/build.gradle.kts`, in `defaultConfig`, replace:

```kotlin
        minSdk = flutter.minSdkVersion
```

with:

```kotlin
        // Glance (androidx.glance:glance-appwidget) requires API 23+.
        minSdk = maxOf(flutter.minSdkVersion, 23)
```

- [ ] **Step 5: Add the Glance dependency**

In `android/app/build.gradle.kts`, inside the existing `dependencies { ... }` block (which already has `coreLibraryDesugaring(...)`), add:

```kotlin
    implementation("androidx.glance:glance-appwidget:1.1.1")
```

> If `1.1.1` fails to resolve against the pinned Compose/Kotlin, fall back to `1.1.0`; the only requirement is the `GlanceAppWidget` / `currentState` / `actionStartActivity` API used in Task 3. Report the chosen version in the commit body.

- [ ] **Step 6: Verify the project still builds with Glance on the classpath**

Run: `cd android && ./gradlew :app:assembleDevDebug && cd ..`
Expected: BUILD SUCCESSFUL. (No Glance code exists yet; this only proves the plugin + dependency resolve and compose compilation is wired.)

- [ ] **Step 7: Commit**

```bash
git add android/settings.gradle.kts android/app/build.gradle.kts
git commit -m "build(phase6): enable jetpack glance + compose for android widget"
```

---

### Task 3: Native Kotlin — Glance widget + receiver

**Files:**
- Create: `android/app/src/main/kotlin/com/sonhoang/pauz/glance/PauzGlanceWidget.kt`
- Create: `android/app/src/main/kotlin/com/sonhoang/pauz/glance/PauzWidgetReceiver.kt`

**Interfaces:**
- Consumes: `androidx.glance:glance-appwidget` (Task 2); `home_widget`'s `HomeWidgetGlanceState`, `HomeWidgetGlanceStateDefinition`, `actionStartActivity` (package `es.antonborri.home_widget`); the data keys `task` / `nextStep` / `snapshotId` written by Dart (Task 1).
- Produces: class `com.sonhoang.pauz.glance.PauzWidgetReceiver` (referenced by Dart `androidName` and by Task 4's manifest).

> Native Glance UI cannot be exercised by `flutter test`; this task is verified by compilation (Step 3) and the manual checklist in Task 4.

- [ ] **Step 1: Create the Glance widget**

Create `android/app/src/main/kotlin/com/sonhoang/pauz/glance/PauzGlanceWidget.kt`:

```kotlin
package com.sonhoang.pauz.glance

import android.content.Context
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.provideContent
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.padding
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import com.sonhoang.pauz.MainActivity
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import es.antonborri.home_widget.actionStartActivity

/**
 * Home-screen Glance widget showing the most recent active snapshot. Reads the
 * `task` / `nextStep` / `snapshotId` keys that the Flutter side writes through
 * `home_widget`. Tapping deep-links into the snapshot's resume screen.
 */
class PauzGlanceWidget : GlanceAppWidget() {

  override val stateDefinition = HomeWidgetGlanceStateDefinition()

  override suspend fun provideGlance(context: Context, id: GlanceId) {
    provideContent { Content(context, currentState()) }
  }

  @Composable
  private fun Content(context: Context, state: HomeWidgetGlanceState) {
    val prefs = state.preferences
    val task = prefs.getString("task", null)?.takeIf { it.isNotEmpty() }
    val nextStep = prefs.getString("nextStep", null)?.takeIf { it.isNotEmpty() }
    val snapshotId = prefs.getString("snapshotId", null)?.takeIf { it.isNotEmpty() }

    if (task == null) {
      Column(
          modifier = GlanceModifier.fillMaxSize().padding(16.dp),
          verticalAlignment = Alignment.Vertical.CenterVertically,
          horizontalAlignment = Alignment.Horizontal.Start,
      ) {
        Text("Pauz", style = TextStyle(fontSize = 18.sp, fontWeight = FontWeight.Bold))
        Text("No active context", style = TextStyle(fontSize = 13.sp))
      }
      return
    }

    val tap =
        if (snapshotId != null) {
          GlanceModifier.clickable(
              onClick =
                  actionStartActivity<MainActivity>(
                      context,
                      Uri.parse("pauz://snapshot/$snapshotId"),
                  ))
        } else {
          GlanceModifier
        }

    Column(
        modifier = GlanceModifier.fillMaxSize().padding(16.dp).then(tap),
        verticalAlignment = Alignment.Vertical.Top,
        horizontalAlignment = Alignment.Horizontal.Start,
    ) {
      Text("NOW", style = TextStyle(fontSize = 11.sp))
      Text(task, style = TextStyle(fontSize = 16.sp, fontWeight = FontWeight.Bold), maxLines = 2)
      if (nextStep != null) {
        Text(nextStep, style = TextStyle(fontSize = 13.sp), maxLines = 3)
      }
    }
  }
}
```

> `Text(..., maxLines = ...)` is supported by Glance's `Text`. If the resolved Glance version rejects `maxLines`, drop that argument — line clamping is cosmetic, not required for the behavior contract.

- [ ] **Step 2: Create the receiver**

Create `android/app/src/main/kotlin/com/sonhoang/pauz/glance/PauzWidgetReceiver.kt`:

```kotlin
package com.sonhoang.pauz.glance

import es.antonborri.home_widget.HomeWidgetGlanceWidgetReceiver

/**
 * App-widget receiver bound to [PauzGlanceWidget]. The class name `PauzWidgetReceiver`
 * must match the `androidName` passed from `HomeWidgetGateway.setData` on the Flutter side.
 */
class PauzWidgetReceiver : HomeWidgetGlanceWidgetReceiver<PauzGlanceWidget>() {
  override val glanceAppWidget = PauzGlanceWidget()
}
```

- [ ] **Step 3: Verify the Kotlin compiles**

Run: `cd android && ./gradlew :app:compileDevDebugKotlin && cd ..`
Expected: BUILD SUCCESSFUL (the widget + receiver compile against Glance + home_widget). The widget is not yet registered, so it won't appear in the picker until Task 4 — that's expected here.

- [ ] **Step 4: Commit**

```bash
git add android/app/src/main/kotlin/com/sonhoang/pauz/glance/PauzGlanceWidget.kt android/app/src/main/kotlin/com/sonhoang/pauz/glance/PauzWidgetReceiver.kt
git commit -m "feat(phase6): glance widget + receiver for android"
```

---

### Task 4: Manifest + resources — register the widget & route taps

**Files:**
- Create: `android/app/src/main/res/xml/pauz_widget_info.xml`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Consumes: `com.sonhoang.pauz.glance.PauzWidgetReceiver` (Task 3); `@layout/glance_default_loading_layout` (shipped by `androidx.glance:glance-appwidget`).
- Produces: a registered, tappable home-screen widget.

- [ ] **Step 1: Create the widget provider info**

Create `android/app/src/main/res/xml/pauz_widget_info.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:initialLayout="@layout/glance_default_loading_layout"
    android:minWidth="180dp"
    android:minHeight="110dp"
    android:resizeMode="horizontal|vertical"
    android:targetCellWidth="3"
    android:targetCellHeight="2"
    android:widgetCategory="home_screen"
    android:updatePeriodMillis="0">
</appwidget-provider>
```

> `updatePeriodMillis="0"` because the widget is push-updated from the app (foreground create/resume/startup), matching iOS — no system polling. `@layout/glance_default_loading_layout` is provided by the Glance library; do not create it.

- [ ] **Step 2: Register the receiver in the manifest**

In `android/app/src/main/AndroidManifest.xml`, add this `<receiver>` inside `<application>`, immediately after the closing `</activity>` of `MainActivity` (before the `flutterEmbedding` meta-data):

```xml
        <receiver
            android:name=".glance.PauzWidgetReceiver"
            android:label="Pauz"
            android:exported="true">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE"/>
            </intent-filter>
            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/pauz_widget_info"/>
        </receiver>
```

- [ ] **Step 3: Add the LAUNCH action filter to MainActivity**

In `android/app/src/main/AndroidManifest.xml`, inside the `<activity android:name=".MainActivity">` element, add a new `<intent-filter>` after the existing `pauz://login-callback` filter (after line 38, before `</activity>`):

```xml
            <!-- home_widget delivers widget-tap deep links (pauz://snapshot/{id})
                 via an explicit intent with this action. The plugin then emits the
                 URI to the Dart widgetClicked / initiallyLaunchedFromHomeWidget streams. -->
            <intent-filter>
                <action android:name="es.antonborri.home_widget.action.LAUNCH"/>
            </intent-filter>
```

- [ ] **Step 4: Build + install the dev flavor**

Run: `fvm flutter run --flavor dev -t lib/main_dev.dart` (Android emulator/device attached)
Expected: app builds, installs, and runs with no manifest-merger or signing errors.

- [ ] **Step 5: Manual verification checklist**

With the dev flavor running on an Android emulator/device, confirm each:

- [ ] Create a snapshot → long-press home screen → Widgets → add **Pauz** → it shows the snapshot's `task` (and `nextStep`).
- [ ] Tap the widget → app opens to the snapshot's resume screen (`/snapshot/{id}`). Test **warm** (app backgrounded) and **cold** (app killed) start.
- [ ] Resume that snapshot, then create a newer one → after foregrounding the app, the widget updates to the newer active snapshot.
- [ ] Resume the only active snapshot (none left active) → widget shows "Pauz / No active context"; tapping it does nothing (or just opens the app).
- [ ] Flavor isolation: install the prod flavor (`fvm flutter run --flavor prod -t lib/main_prod.dart`) → its widget does not show the dev flavor's data.

Record the results in the PR description.

- [ ] **Step 6: Commit**

```bash
git add android/app/src/main/res/xml/pauz_widget_info.xml android/app/src/main/AndroidManifest.xml
git commit -m "feat(phase6): register android widget + route widget taps"
```

---

### Task 5: Finish — full gate + PR

- [ ] **Step 1: Format + gate**

Run: `fvm dart format .` then `fvm dart format --output=none --set-exit-if-changed .`
Then: `fvm flutter analyze --fatal-infos && fvm flutter test`
Expected: format clean; analyze clean; all tests pass.

- [ ] **Step 2: Commit any formatting**

```bash
git add -A && git commit -m "style(phase6): format" || echo "nothing to format"
```

- [ ] **Step 3: Push + open PR to develop**

```bash
git push -u origin feature/phase-6-android-widget
gh pr create --base develop --head feature/phase-6-android-widget \
  --title "feat: Phase 6 — Android home-screen widget (Glance)" \
  --body "Implements docs/superpowers/specs/2026-06-22-phase6-android-widget-design.md: a Jetpack Glance home-screen widget showing the latest active snapshot, tappable to deep-link into its resume screen. Reuses the existing platform-agnostic Dart widget layer (selector, parser, WidgetSyncService) unchanged except for adding androidName to HomeWidgetGateway. Native Glance UI verified by the manual checklist (see Task 4 Step 5 results below)."
```

Paste the Task 4 Step 5 checklist results into the PR body.

- [ ] **Step 4: Confirm CI green**

Run: `gh pr checks --watch`
Expected: the format/analyze/test workflow passes.

---

## Self-Review

**1. Spec coverage:**
- Android home-screen widget, Glance → Tasks 2 (deps), 3 (widget), 4 (registration). ✅
- Most-recent active snapshot, `task` + `nextStep` → reused `currentActiveSnapshot` (unchanged) + Task 3 render. ✅
- Placeholder when no active, no deep link → Task 3 (`task == null` branch, no `clickable`). ✅
- Tap → `pauz://snapshot/{id}` → resume screen → Task 3 (`actionStartActivity` URI), Task 4 (LAUNCH filter), reused `widgetRouteForUri` + `widgetSyncControllerProvider` (unchanged). ✅
- One-line Dart delta (`androidName`) → Task 1. ✅
- Flavor isolation automatic → no extra task; noted in constraints. ✅
- Always on, no toggle → no Settings change in any task. ✅
- minSdk ≥ 23 for Glance → Task 2 Step 4. ✅
- No new user-facing Flutter strings / i18n → confirmed; native text is literal "Pauz" / "No active context". ✅
- Testing: pure layer already covered, native via manual checklist → Task 4 Step 5. ✅

**2. Placeholder scan:** No TBD/TODO. Every code step shows complete code. The only manual step (Task 4 Step 5) is inherent to native widget UI and lists exact actions. Version-fallback notes (Glance 1.1.1→1.1.0, `maxLines`) give explicit alternatives, not placeholders. ✅

**3. Type consistency:** Receiver class `PauzWidgetReceiver` is identical in Task 1 (`androidName = 'PauzWidgetReceiver'`), Task 3 (class name), and Task 4 (`.glance.PauzWidgetReceiver`). Data keys `task`/`nextStep`/`snapshotId` match `HomeWidgetGateway.setData` (existing) and Task 3 reads. `PauzGlanceWidget` is produced in Task 3 Step 1 and referenced in Task 3 Step 2's receiver. The `LAUNCH` action string `es.antonborri.home_widget.action.LAUNCH` matches home_widget's `HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION`. `@xml/pauz_widget_info` (Task 4 Step 1 filename) matches the meta-data resource (Task 4 Step 2). ✅
