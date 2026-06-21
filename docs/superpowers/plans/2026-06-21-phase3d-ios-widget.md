# Phase 3D — iOS Widget Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show the user's most recent active snapshot on the iOS lock screen (`.accessoryRectangular`) and home screen (`systemSmall`), with a tap that deep-links into the snapshot's resume screen.

**Architecture:** A pure selector (`currentActiveSnapshot`) + deep-link parser feed a `WidgetSyncService` that pushes data through a `WidgetGateway` interface (real impl wraps the `home_widget` package; tests use a fake). A Riverpod controller listens to `allSnapshotsProvider` and routes widget taps via `go_router` — mirroring the existing reminder split (`ReminderNotifier`/`FlnReminderNotifier` + `reminderControllerProvider`). The native WidgetKit UI reads a shared App Group `UserDefaults`.

**Tech Stack:** Flutter, Riverpod, `home_widget`, gen-l10n, Swift/WidgetKit.

## Global Constraints

- Flutter 3.44.2 (`.fvmrc`), Dart `^3.12.2`. Run all Flutter/Dart commands through `fvm` (e.g. `fvm flutter test`).
- All artifacts (code, comments, commit messages, docs) in English; Vietnamese only inside `app_vi.arb` values. (This slice adds no user-facing Flutter strings; the native placeholder text is the literal app name "Pauz".)
- iOS only. Android Glance is out of scope (post-MVP).
- Widget content = the most recent **active** snapshot (`status == 'active'`, max `createdAt`): `task` + `nextStep`. No active snapshot → static "Pauz" placeholder, no deep link.
- App Group is per-flavor, derived from the bundle id: `group.app.pauz.dev` / `group.app.pauz.qc` / `group.app.pauz` (prod).
- Widget refresh runs only while the app is foreground/active (create, resume, startup). No background refresh.
- Deep link scheme `pauz://` is already registered in `ios/Runner/Info.plist`. Widget taps use `pauz://snapshot/{id}`.
- The widget is always on; no Settings toggle.
- `Snapshot` (Drift) is imported from `lib/data/local/database.dart`. Relevant fields: `String id`, `String task`, `String? nextStep`, `String status`, `int createdAt`.
- CI gate (keep green): `fvm dart format --output=none --set-exit-if-changed .`, `fvm flutter analyze --fatal-infos`, `fvm flutter test`.
- Work on branch `feature/3d-widget` (already created off `develop`); final PR targets `develop`.

---

### Task 1: Add home_widget dependency

**Files:**
- Modify: `pubspec.yaml`

**Interfaces:**
- Produces: `package:home_widget/home_widget.dart` importable.

- [ ] **Step 1: Add dependency**

In `pubspec.yaml` under `dependencies:` (after `connectivity_plus`), add:

```yaml
  home_widget: ^0.7.0
```

- [ ] **Step 2: Install + verify**

Run: `fvm flutter pub get && fvm flutter analyze --fatal-infos`
Expected: resolves without conflict; "No issues found!". If `^0.7.0` does not resolve against the pinned SDK, use the latest version that does (report the chosen version) — the only requirement is the `setAppGroupId` / `saveWidgetData` / `updateWidget` / `widgetClicked` / `initiallyLaunchedFromHomeWidget` API used in Task 5.

- [ ] **Step 3: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "build: add home_widget for ios widget"
```
(`pubspec.lock` may be git-ignored; if `git add` reports nothing for it, that's fine.)

---

### Task 2: Env.appGroupId per flavor

**Files:**
- Modify: `lib/app/env.dart`
- Test: `test/app/env_test.dart`

**Interfaces:**
- Produces: `String Env.appGroupId` — `group.app.pauz.dev` (dev), `group.app.pauz.qc` (qc), `group.app.pauz` (prod).

- [ ] **Step 1: Write the failing test**

Create `test/app/env_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/env.dart';

void main() {
  test('appGroupId is the per-flavor App Group derived from the bundle id', () {
    expect(const Env.dev().appGroupId, 'group.app.pauz.dev');
    expect(const Env.qc().appGroupId, 'group.app.pauz.qc');
    expect(const Env.prod().appGroupId, 'group.app.pauz');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/app/env_test.dart`
Expected: FAIL — `appGroupId` is not defined on `Env`.

- [ ] **Step 3: Write the implementation**

In `lib/app/env.dart`:

1. Add `required this.appGroupId,` to the private `const Env._({...})` constructor (after `supabaseAnonKey`).
2. Add `appGroupId` to each named constructor's initializer list:
   - `Env.dev()`: `appGroupId = 'group.app.pauz.dev',`
   - `Env.qc()`: `appGroupId = 'group.app.pauz.qc',`
   - `Env.prod()`: `appGroupId = 'group.app.pauz',`
3. Add the field with the others: `final String appGroupId;`

The result for `Env.dev()` (mirror for qc/prod):

```dart
  const Env.dev()
    : flavor = Flavor.dev,
      appName = 'Pauz Dev',
      bannerColor = const Color(0xFFB7472A),
      supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED'),
      supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED'),
      appGroupId = 'group.app.pauz.dev';
```

And the field block:

```dart
  final Flavor flavor;
  final String appName;
  final Color bannerColor;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String appGroupId;
```

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/app/env_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/app/env.dart test/app/env_test.dart
git commit -m "feat: per-flavor appGroupId on Env"
```

---

### Task 3: Pure widget logic — current-context selector + deep-link parser

**Files:**
- Create: `lib/features/widget/current_context.dart`
- Test: `test/features/widget/current_context_test.dart`

**Interfaces:**
- Consumes: `Snapshot` from `lib/data/local/database.dart`.
- Produces:
  - `Snapshot? currentActiveSnapshot(List<Snapshot> snapshots)` — the `status == 'active'` snapshot with the greatest `createdAt`; `null` if none.
  - `String? widgetRouteForUri(Uri uri)` — `/snapshot/{id}` for `pauz://snapshot/{id}`; `null` otherwise.

- [ ] **Step 1: Write the failing test**

Create `test/features/widget/current_context_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/widget/current_context.dart';

Snapshot _snap({
  required String id,
  required String status,
  required int createdAt,
}) {
  return Snapshot(
    id: id,
    userId: 'u',
    task: 'task-$id',
    nextStep: 'next-$id',
    tags: '[]',
    links: '[]',
    status: status,
    createdAt: createdAt,
    updatedAt: createdAt,
    isSynced: false,
  );
}

void main() {
  group('currentActiveSnapshot', () {
    test('returns the active snapshot with the greatest createdAt', () {
      final list = [
        _snap(id: 'a', status: 'active', createdAt: 100),
        _snap(id: 'b', status: 'active', createdAt: 300),
        _snap(id: 'c', status: 'active', createdAt: 200),
      ];
      expect(currentActiveSnapshot(list)?.id, 'b');
    });

    test('ignores resumed snapshots even if newer', () {
      final list = [
        _snap(id: 'a', status: 'active', createdAt: 100),
        _snap(id: 'b', status: 'resumed', createdAt: 500),
      ];
      expect(currentActiveSnapshot(list)?.id, 'a');
    });

    test('returns null for an empty list', () {
      expect(currentActiveSnapshot([]), isNull);
    });

    test('returns null when there are no active snapshots', () {
      final list = [_snap(id: 'a', status: 'resumed', createdAt: 100)];
      expect(currentActiveSnapshot(list), isNull);
    });
  });

  group('widgetRouteForUri', () {
    test('maps pauz://snapshot/{id} to /snapshot/{id}', () {
      expect(
        widgetRouteForUri(Uri.parse('pauz://snapshot/abc-123')),
        '/snapshot/abc-123',
      );
    });

    test('returns null for an unrelated scheme', () {
      expect(widgetRouteForUri(Uri.parse('https://example.com/snapshot/x')),
          isNull);
    });

    test('returns null for a pauz uri that is not a snapshot link', () {
      expect(widgetRouteForUri(Uri.parse('pauz://login-callback')), isNull);
    });

    test('returns null when the id is missing', () {
      expect(widgetRouteForUri(Uri.parse('pauz://snapshot/')), isNull);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/features/widget/current_context_test.dart`
Expected: FAIL — `current_context.dart` does not exist.

- [ ] **Step 3: Write the implementation**

Create `lib/features/widget/current_context.dart`:

```dart
import '../../data/local/database.dart';

/// The most recent *active* snapshot — the one the widget should surface so the
/// user can resume it. Returns `null` when nothing is active.
Snapshot? currentActiveSnapshot(List<Snapshot> snapshots) {
  Snapshot? best;
  for (final s in snapshots) {
    if (s.status != 'active') continue;
    if (best == null || s.createdAt > best.createdAt) best = s;
  }
  return best;
}

/// Parses a widget-tap deep link into a router path.
///
/// `pauz://snapshot/{id}` -> `/snapshot/{id}`. Anything else -> `null`.
String? widgetRouteForUri(Uri uri) {
  if (uri.scheme != 'pauz') return null;
  if (uri.host != 'snapshot') return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty) return null;
  return '/snapshot/${segments.first}';
}
```

> Note on URI parsing: in `pauz://snapshot/abc-123`, `host` is `snapshot` and `pathSegments` is `['abc-123']`. `pauz://snapshot/` has an empty path, so `segments` is empty → `null`.

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/features/widget/current_context_test.dart`
Expected: PASS (all 8 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/features/widget/current_context.dart test/features/widget/current_context_test.dart
git commit -m "feat: widget current-context selector + deep-link parser"
```

---

### Task 4: WidgetGateway interface + WidgetSyncService

**Files:**
- Create: `lib/services/widget_gateway.dart`
- Create: `lib/services/widget_sync_service.dart`
- Test: `test/services/widget_sync_service_test.dart`

**Interfaces:**
- Consumes: `currentActiveSnapshot` (Task 3); `Snapshot` from `lib/data/local/database.dart`.
- Produces:
  - `abstract class WidgetGateway { Future<void> init(); Future<void> setData(Snapshot? snapshot); }`
  - `class FakeWidgetGateway implements WidgetGateway` with `List<Snapshot?> dataCalls`.
  - `class WidgetSyncService { WidgetSyncService(WidgetGateway gateway); Future<void> sync(List<Snapshot> snapshots); }` — calls `gateway.setData` only when the resolved active-snapshot id changes.

- [ ] **Step 1: Create the gateway interface + fake**

Create `lib/services/widget_gateway.dart`:

```dart
import '../data/local/database.dart';

/// Abstraction over the `home_widget` package so [WidgetSyncService] stays
/// unit-testable. Real impl: HomeWidgetGateway. Test impl: FakeWidgetGateway.
///
/// Tap routing lives only on the concrete [HomeWidgetGateway] (via an `onClick`
/// callback), mirroring how `onTap` lives only on `FlnReminderNotifier`.
abstract class WidgetGateway {
  /// Sets the App Group id and starts listening for widget taps.
  Future<void> init();

  /// Pushes the current snapshot to the widget, or clears it when `null`.
  Future<void> setData(Snapshot? snapshot);
}

/// In-memory fake for tests. Records every [setData] argument.
class FakeWidgetGateway implements WidgetGateway {
  final List<Snapshot?> dataCalls = [];

  @override
  Future<void> init() async {}

  @override
  Future<void> setData(Snapshot? snapshot) async => dataCalls.add(snapshot);
}
```

- [ ] **Step 2: Write the failing test**

Create `test/services/widget_sync_service_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/services/widget_gateway.dart';
import 'package:pauz/services/widget_sync_service.dart';

Snapshot _snap({
  required String id,
  required String status,
  required int createdAt,
}) {
  return Snapshot(
    id: id,
    userId: 'u',
    task: 'task-$id',
    nextStep: 'next-$id',
    tags: '[]',
    links: '[]',
    status: status,
    createdAt: createdAt,
    updatedAt: createdAt,
    isSynced: false,
  );
}

void main() {
  late FakeWidgetGateway gateway;
  late WidgetSyncService service;

  setUp(() {
    gateway = FakeWidgetGateway();
    service = WidgetSyncService(gateway);
  });

  test('pushes the current active snapshot', () async {
    await service.sync([_snap(id: 'a', status: 'active', createdAt: 100)]);
    expect(gateway.dataCalls, hasLength(1));
    expect(gateway.dataCalls.single?.id, 'a');
  });

  test('pushes null when there is no active snapshot', () async {
    await service.sync([_snap(id: 'a', status: 'resumed', createdAt: 100)]);
    expect(gateway.dataCalls, hasLength(1));
    expect(gateway.dataCalls.single, isNull);
  });

  test('does not re-push when the active id is unchanged', () async {
    final list = [_snap(id: 'a', status: 'active', createdAt: 100)];
    await service.sync(list);
    await service.sync(list);
    expect(gateway.dataCalls, hasLength(1));
  });

  test('pushes again when the active snapshot changes', () async {
    await service.sync([_snap(id: 'a', status: 'active', createdAt: 100)]);
    await service.sync([
      _snap(id: 'a', status: 'active', createdAt: 100),
      _snap(id: 'b', status: 'active', createdAt: 200),
    ]);
    expect(gateway.dataCalls.map((s) => s?.id).toList(), ['a', 'b']);
  });

  test('pushes null once when active becomes empty, then stays quiet',
      () async {
    await service.sync([_snap(id: 'a', status: 'active', createdAt: 100)]);
    await service.sync([_snap(id: 'a', status: 'resumed', createdAt: 100)]);
    await service.sync(const []);
    expect(gateway.dataCalls.map((s) => s?.id).toList(), ['a', null]);
  });
}
```

- [ ] **Step 3: Run test to verify it fails**

Run: `fvm flutter test test/services/widget_sync_service_test.dart`
Expected: FAIL — `widget_sync_service.dart` does not exist.

- [ ] **Step 4: Write the implementation**

Create `lib/services/widget_sync_service.dart`:

```dart
import '../data/local/database.dart';
import '../features/widget/current_context.dart';
import 'widget_gateway.dart';

/// Pushes the current active snapshot to the home/lock-screen widget,
/// de-duplicating so the widget is only updated when the surfaced snapshot
/// actually changes.
class WidgetSyncService {
  WidgetSyncService(this._gateway);

  final WidgetGateway _gateway;

  bool _pushed = false;
  String? _lastId;

  Future<void> sync(List<Snapshot> snapshots) async {
    final current = currentActiveSnapshot(snapshots);
    final id = current?.id;
    if (_pushed && id == _lastId) return;
    _pushed = true;
    _lastId = id;
    await _gateway.setData(current);
  }
}
```

- [ ] **Step 5: Run test to verify it passes**

Run: `fvm flutter test test/services/widget_sync_service_test.dart`
Expected: PASS (all 5 tests).

- [ ] **Step 6: Commit**

```bash
git add lib/services/widget_gateway.dart lib/services/widget_sync_service.dart test/services/widget_sync_service_test.dart
git commit -m "feat: widget gateway interface + sync service"
```

---

### Task 5: HomeWidgetGateway impl + provider/bootstrap wiring

**Files:**
- Create: `lib/services/home_widget_gateway.dart`
- Modify: `lib/providers/providers.dart`
- Modify: `lib/bootstrap.dart`

**Interfaces:**
- Consumes: `WidgetGateway` (Task 4), `WidgetSyncService` (Task 4), `widgetRouteForUri` (Task 3), `Env.appGroupId` (Task 2), `allSnapshotsProvider` / `envProvider` / `routerProvider` (existing).
- Produces: `widgetGatewayProvider` (`Provider<WidgetGateway>`); `widgetSyncControllerProvider` (`Provider<void>`).

This task is verified by `flutter analyze` + the full test suite (the real gateway wraps a platform plugin and is not unit-tested, like `FlnReminderNotifier`).

- [ ] **Step 1: Write the real gateway**

Create `lib/services/home_widget_gateway.dart`:

```dart
import 'package:home_widget/home_widget.dart';

import '../data/local/database.dart';
import 'widget_gateway.dart';

/// `home_widget`-backed [WidgetGateway]. Writes `task` / `nextStep` /
/// `snapshotId` into the App Group `UserDefaults` the WidgetKit extension reads,
/// and surfaces widget taps through [onClick].
class HomeWidgetGateway implements WidgetGateway {
  HomeWidgetGateway(this._appGroupId);

  final String _appGroupId;
  static const _iOSWidgetName = 'PauzWidget';

  /// Called with the tap URI (e.g. `pauz://snapshot/{id}`) when the user taps
  /// the widget — both warm taps and cold-start launch.
  void Function(Uri uri)? onClick;

  @override
  Future<void> init() async {
    await HomeWidget.setAppGroupId(_appGroupId);
    HomeWidget.widgetClicked.listen((uri) {
      if (uri != null) onClick?.call(uri);
    });
    final launch = await HomeWidget.initiallyLaunchedFromHomeWidget();
    if (launch != null) onClick?.call(launch);
  }

  @override
  Future<void> setData(Snapshot? snapshot) async {
    await HomeWidget.saveWidgetData<String>('task', snapshot?.task ?? '');
    await HomeWidget.saveWidgetData<String>(
      'nextStep',
      snapshot?.nextStep ?? '',
    );
    await HomeWidget.saveWidgetData<String>('snapshotId', snapshot?.id ?? '');
    await HomeWidget.updateWidget(iOSName: _iOSWidgetName);
  }
}
```

- [ ] **Step 2: Add the providers**

In `lib/providers/providers.dart`, add the imports (with the other `../services/...` and `../features/...` imports near the top):

```dart
import '../features/widget/current_context.dart';
import '../services/home_widget_gateway.dart';
import '../services/widget_gateway.dart';
import '../services/widget_sync_service.dart';
```

Then add these providers (place them after `reminderControllerProvider`, before `StatsPeriodNotifier`):

```dart
final widgetGatewayProvider = Provider<WidgetGateway>(
  (ref) => HomeWidgetGateway(ref.watch(envProvider).appGroupId),
);

/// Eager — initializes the widget bridge, routes widget taps, and pushes the
/// current active snapshot to the widget whenever the snapshot stream changes.
/// Activate via [ref.watch] in bootstrap (like [reminderControllerProvider]).
final widgetSyncControllerProvider = Provider<void>((ref) {
  final gateway = ref.watch(widgetGatewayProvider);
  final service = WidgetSyncService(gateway);

  if (gateway is HomeWidgetGateway) {
    gateway.onClick = (uri) {
      final route = widgetRouteForUri(uri);
      if (route == null) return;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(routerProvider).go(route),
      );
    };
  }
  unawaited(gateway.init());

  ref.listen<AsyncValue<List<Snapshot>>>(allSnapshotsProvider, (prev, next) {
    final list = next.value;
    if (list == null) return;
    unawaited(service.sync(list));
  }, fireImmediately: true);
});
```

> `WidgetsBinding`, `unawaited`, and `AsyncValue` are already imported/available in `providers.dart` (used by `syncControllerProvider` / `reminderControllerProvider`). If `flutter analyze` flags a missing import, add `import 'dart:async';` (for `unawaited`) and/or `import 'package:flutter/widgets.dart';` (for `WidgetsBinding`) — but check first; they are most likely already present.

- [ ] **Step 3: Wire bootstrap**

In `lib/bootstrap.dart`, inside `PauzApp.build`, add the eager watch alongside the others:

```dart
    ref.watch(syncControllerProvider); // eagerly start auth listener + triggers
    ref.watch(reminderControllerProvider); // eagerly start reminder scheduler
    ref.watch(widgetSyncControllerProvider); // eagerly start widget bridge
```

- [ ] **Step 4: Verify (analyze + full suite)**

Run: `fvm flutter analyze --fatal-infos && fvm flutter test`
Expected: "No issues found!"; all tests pass (no regressions; new Task 3/4 tests still green).

- [ ] **Step 5: Commit**

```bash
git add lib/services/home_widget_gateway.dart lib/providers/providers.dart lib/bootstrap.dart
git commit -m "feat: wire home_widget gateway + tap routing"
```

---

### Task 6: iOS WidgetKit extension (manual target + provided files)

> **You create the Xcode target; this task provides every file and exact value to drop in.** WidgetKit UI cannot be exercised by `flutter test` — this task is verified by the manual checklist in Step 7. Commit only the files that live in the repo tree.

**Files:**
- Create: `ios/PauzWidget/PauzWidget.swift`
- Create (via Xcode, then replace contents): `ios/PauzWidget/Info.plist`
- Create: `ios/PauzWidget/PauzWidget.entitlements`
- Create: `ios/Runner/Runner.entitlements`
- Modify: `ios/Flutter/Dev.xcconfig`, `ios/Flutter/QC.xcconfig`, `ios/Flutter/Prod.xcconfig`

- [ ] **Step 1: Create the Widget Extension target in Xcode**

1. Open `ios/Runner.xcworkspace` in Xcode.
2. **File → New → Target… → Widget Extension**. Product Name: `PauzWidget`. Uncheck "Include Configuration App Intent". Uncheck "Include Live Activity". Finish. When prompted to activate the new scheme, click **Activate**.
3. This creates a `PauzWidget` group with `PauzWidget.swift`, `Info.plist`, and `Assets.xcassets`. Xcode writes the correct `project.pbxproj` target entries — do not hand-edit `project.pbxproj`.
4. Set the **Deployment Target** of the `PauzWidget` target to match `Runner` (e.g. iOS 14.0+; lock-screen `.accessoryRectangular` requires iOS 16+, which the family check handles at runtime).

- [ ] **Step 2: Add the App Group capability to both targets**

For **each** target — `Runner` **and** `PauzWidget` — in **Signing & Capabilities**:

1. Select the target → **+ Capability → App Groups**.
2. Add the group matching the flavor you build. Because the bundle id changes per flavor, add all three groups you will run: `group.app.pauz.dev`, `group.app.pauz.qc`, `group.app.pauz`. (Xcode writes these into each target's `.entitlements`; Step 4 replaces those files with the `$(APP_GROUP_ID)` form so the active flavor is selected automatically — keep whichever approach builds cleanly for you; the `$(APP_GROUP_ID)` form is preferred.)
3. Ensure both targets use the same Team for signing.

- [ ] **Step 3: Replace `ios/PauzWidget/PauzWidget.swift`**

Replace the generated file contents with:

```swift
import WidgetKit
import SwiftUI

private func appGroupId() -> String {
    Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String ?? ""
}

struct PauzEntry: TimelineEntry {
    let date: Date
    let task: String?
    let nextStep: String?
    let snapshotId: String?
}

struct PauzProvider: TimelineProvider {
    func placeholder(in context: Context) -> PauzEntry {
        PauzEntry(date: Date(), task: nil, nextStep: nil, snapshotId: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (PauzEntry) -> Void) {
        completion(readEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PauzEntry>) -> Void) {
        completion(Timeline(entries: [readEntry()], policy: .never))
    }

    private func readEntry() -> PauzEntry {
        let defaults = UserDefaults(suiteName: appGroupId())
        func nonEmpty(_ key: String) -> String? {
            let value = defaults?.string(forKey: key)
            return (value?.isEmpty == false) ? value : nil
        }
        return PauzEntry(
            date: Date(),
            task: nonEmpty("task"),
            nextStep: nonEmpty("nextStep"),
            snapshotId: nonEmpty("snapshotId")
        )
    }
}

struct PauzWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: PauzProvider.Entry

    private var deepLink: URL? {
        guard let id = entry.snapshotId else { return nil }
        return URL(string: "pauz://snapshot/\(id)")
    }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            rectangular
        default:
            small
        }
    }

    @ViewBuilder private var rectangular: some View {
        if let task = entry.task {
            VStack(alignment: .leading, spacing: 1) {
                Text(task).font(.headline).lineLimit(1)
                if let next = entry.nextStep {
                    Text(next).font(.caption2).lineLimit(1)
                }
            }
            .widgetURL(deepLink)
        } else {
            Text("Pauz").font(.headline)
        }
    }

    @ViewBuilder private var small: some View {
        if let task = entry.task {
            VStack(alignment: .leading, spacing: 6) {
                Text("NOW").font(.caption2).foregroundColor(.secondary)
                Text(task).font(.headline).lineLimit(2)
                if let next = entry.nextStep {
                    Text(next).font(.footnote).foregroundColor(.secondary).lineLimit(3)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding()
            .widgetURL(deepLink)
        } else {
            VStack {
                Text("Pauz").font(.headline)
                Text("No active context").font(.caption).foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
    }
}

@main
struct PauzWidget: Widget {
    let kind = "PauzWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PauzProvider()) { entry in
            if #available(iOS 17.0, *) {
                PauzWidgetEntryView(entry: entry)
                    .containerBackground(.fill.tertiary, for: .widget)
            } else {
                PauzWidgetEntryView(entry: entry)
                    .padding()
                    .background(Color(.systemBackground))
            }
        }
        .configurationDisplayName("Pauz")
        .description("Resume your latest context.")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}
```

- [ ] **Step 4: App Group entitlements + Info.plist key + xcconfig**

**`ios/Flutter/Dev.xcconfig`** — append:

```
APP_GROUP_ID = group.$(PRODUCT_BUNDLE_IDENTIFIER)
```

Do the same in **`ios/Flutter/QC.xcconfig`** and **`ios/Flutter/Prod.xcconfig`**. (Result: `group.app.pauz.dev`, `group.app.pauz.qc`, `group.app.pauz` — matching `Env.appGroupId`.)

**`ios/Runner/Runner.entitlements`** — create (or merge if it already exists) with:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>$(APP_GROUP_ID)</string>
	</array>
</dict>
</plist>
```

**`ios/PauzWidget/PauzWidget.entitlements`** — same contents as `Runner.entitlements` above.

In **Build Settings** for both `Runner` and `PauzWidget`, set **Code Signing Entitlements** to the respective `.entitlements` path (Xcode does this automatically when you add the capability; verify the path points at the file above). Also add `APP_GROUP_ID = group.$(PRODUCT_BUNDLE_IDENTIFIER)` as a **User-Defined** build setting on the `PauzWidget` target (the extension does not inherit the Flutter xcconfig) so its entitlement resolves per flavor.

**`ios/PauzWidget/Info.plist`** — add the `AppGroupId` key (so Swift's `appGroupId()` resolves at runtime) inside the top-level `<dict>`, alongside the Xcode-generated `NSExtension` entry:

```xml
	<key>AppGroupId</key>
	<string>$(APP_GROUP_ID)</string>
```

> Do not delete the `NSExtension` / `CFBundle*` entries Xcode generated in `Info.plist` — only add the `AppGroupId` row.

- [ ] **Step 5: Build the widget**

Run a dev build to a simulator/device:

`fvm flutter run --flavor dev -t lib/main_dev.dart`

Expected: the app builds and runs with no signing/entitlement errors. (If automatic signing complains about the App Group, confirm the group exists in the Apple Developer portal for each app id, or use a simulator where provisioning is relaxed.)

- [ ] **Step 6: Commit the repo-tracked native files**

```bash
git add ios/PauzWidget/PauzWidget.swift ios/PauzWidget/Info.plist ios/PauzWidget/PauzWidget.entitlements ios/Runner/Runner.entitlements ios/Flutter/Dev.xcconfig ios/Flutter/QC.xcconfig ios/Flutter/Prod.xcconfig ios/Runner.xcodeproj/project.pbxproj
git commit -m "feat: ios widgetkit extension (lock screen + home)"
```

> `project.pbxproj` is included because Xcode modified it when you added the target — that change must be committed for the target to exist for other clones/CI.

- [ ] **Step 7: Manual verification checklist**

With the dev flavor running on a device/simulator, confirm each:

- [ ] Create a snapshot → add the **home-screen `systemSmall`** widget → it shows the snapshot's `task` (and `nextStep`).
- [ ] Add the **lock-screen rectangular** widget → it shows `task` + `nextStep`.
- [ ] Tap the home widget → app opens to the snapshot's resume screen (`/snapshot/{id}`). Test both warm (app backgrounded) and cold (app killed) start.
- [ ] Resume that snapshot, then create a newer one → widget updates to the newer active snapshot after the app is foregrounded.
- [ ] Resume the only active snapshot (none left active) → widget shows the "Pauz / No active context" placeholder; tapping it just opens the app (no resume route).
- [ ] Flavor isolation: dev widget data does not appear for a prod build (different App Group).

Record the result in the PR description.

---

### Task 7: Finish — full gate + PR

- [ ] **Step 1: Format + gate**

Run: `fvm dart format .` then `fvm dart format --output=none --set-exit-if-changed .`
Then: `fvm flutter analyze --fatal-infos && fvm flutter test`
Expected: format clean; analyze clean; all tests pass.

- [ ] **Step 2: Commit any formatting**

```bash
git add -A && git commit -m "style: format widget code" || echo "nothing to format"
```

- [ ] **Step 3: Push + open PR to develop**

```bash
git push -u origin feature/3d-widget
gh pr create --base develop --head feature/3d-widget \
  --title "feat: Phase 3D — iOS widget (lock screen + home)" \
  --body "Implements docs/superpowers/specs/2026-06-21-phase3d-ios-widget-design.md: a WidgetKit lock-screen + home-screen widget showing the latest active snapshot, tappable to deep-link into its resume screen. Pure selector + deep-link parser are unit-tested; WidgetSyncService is tested via a fake gateway; the real gateway wraps home_widget. Native WidgetKit UI verified by the manual checklist (see Task 6 Step 7 results below)."
```

Paste the Task 6 Step 7 checklist results into the PR body.

- [ ] **Step 4: Confirm CI green**

Run: `gh pr checks --watch`
Expected: "Format, analyze & test" passes.

---

## Self-Review

**1. Spec coverage:**
- iOS-only, lock-screen `.accessoryRectangular` + home `systemSmall` → Task 6 (`supportedFamilies`). ✅
- Most-recent active snapshot, `task` + `nextStep` → Task 3 (`currentActiveSnapshot`), Task 6 views. ✅
- Static placeholder when no active, no CTA → Task 6 (placeholder branch, no `widgetURL`). ✅
- Tap → `pauz://snapshot/{id}` → resume screen → Task 3 (`widgetRouteForUri`), Task 5 (onClick → router), Task 6 (`.widgetURL`). ✅
- App Group per-flavor `group.app.pauz[.dev/.qc]` → Task 2 (`Env.appGroupId`), Task 6 (xcconfig `APP_GROUP_ID`, entitlements). ✅
- Update only while foreground (create/resume/startup) → Task 5 (`ref.listen(allSnapshotsProvider, fireImmediately: true)`). ✅
- Always on, no toggle → no Settings change in any task. ✅
- Dart split pure/interface/impl/service (mirror reminders) → Tasks 3/4/5. ✅
- Tests: pure selector + parser, sync service via fake, native manual → Tasks 3, 4, 6. ✅
- User creates Xcode target; this provides files → Task 6 Steps 1–4. ✅

**2. Placeholder scan:** No TBD/TODO; every code step shows complete code. The only "manual" steps are inherent native/Xcode actions (Task 6), each with exact values. ✅

**3. Type consistency:** `currentActiveSnapshot(List<Snapshot>) -> Snapshot?` and `widgetRouteForUri(Uri) -> String?` (Task 3) are used unchanged in Tasks 4/5. `WidgetGateway.init()/setData(Snapshot?)` (Task 4) implemented by `FakeWidgetGateway` (Task 4) and `HomeWidgetGateway` (Task 5). `WidgetSyncService(WidgetGateway)` / `.sync(List<Snapshot>)` consistent across Task 4 test + Task 5 wiring. `Env.appGroupId` (Task 2) matches the xcconfig-derived values (Task 6) and is read in `widgetGatewayProvider` (Task 5). Swift keys `task`/`nextStep`/`snapshotId` match `HomeWidgetGateway.setData` (Task 5). Widget name `PauzWidget` matches `updateWidget(iOSName:)` (Task 5) and the Swift `kind`/target (Task 6). ✅
