# Phase 3D — iOS Widget Design

**Date:** 2026-06-21
**Status:** Approved
**Scope:** A WidgetKit widget (lock screen + home screen) that shows the user's most recent active snapshot so they can resume it from outside the app. Fourth slice of Phase 3 (Week 3). Independent of 3A reminders, 3B stats, 3C links/projects.

## Goal

Surface the latest active snapshot (`task` + `nextStep`) on the iOS lock screen and home screen. Tapping it deep-links into the snapshot's detail/resume screen. This is the app's headline differentiator: resume your context without opening the app first.

## Current state

- URL scheme `pauz://` is already registered in `ios/Runner/Info.plist`, but nothing in Flutter currently routes `pauz://` URLs. Reminders (3A) route taps via `flutter_local_notifications` payloads + `go_router`, not via the URL scheme.
- No `home_widget` package, no App Group entitlement, no Widget Extension target yet.
- iOS flavors have distinct bundle ids via `ios/Flutter/{Dev,QC,Prod}.xcconfig`: `app.pauz.dev` / `app.pauz.qc` / `app.pauz` (prod).
- `Snapshot` (Drift) has `id`, `task`, `nextStep` (nullable), `status` (`'active'` → `'resumed'` after resume), `createdAt` (int epoch). Resume sets `status: 'resumed'`, `resumedAt`, in `SnapshotRepository`.
- Providers expose `allSnapshotsProvider` (`StreamProvider<List<Snapshot>>`). The reminder layer uses an interface (`ReminderNotifier`) + impl (`FlnReminderNotifier`) — this slice mirrors that split.

## Decisions

- **Platform:** iOS only. Android Glance is deferred to post-MVP (per roadmap).
- **Surfaces:** lock screen `.accessoryRectangular` + home screen `systemSmall`, sharing one data source.
- **Content:** the most recent **active** snapshot (`status == 'active'`, max `createdAt`): `task` (bold) + `nextStep`. When there is no active snapshot, show a **static placeholder** (app name/logo) — no CTA.
- **Tap:** with an active snapshot → `pauz://snapshot/{id}` → detail/resume screen. Empty placeholder → just opens the app (no special route).
- **App Group:** per-flavor, derived from the bundle id: `group.app.pauz.dev` / `group.app.pauz.qc` / `group.app.pauz` (prod). Three isolated containers; dev/qc/prod widget data never mix.
- **Update timing:** the widget is refreshed only while the app is foreground/active (create, resume, app startup). `home_widget` cannot reliably run Dart in the background — acceptable for MVP.
- **No settings toggle:** the widget is always on (YAGNI).

## Architecture

Pure compute + interface + impl + service, matching the repo's existing reminder split.

### Dart side

| File | Action | Responsibility |
|------|--------|----------------|
| `lib/features/widget/current_context.dart` | create | **Pure.** `Snapshot? currentActiveSnapshot(List<Snapshot>)` — the active snapshot with the max `createdAt`; `null` if none. No I/O. |
| `lib/services/widget_gateway.dart` | create | **Interface** `WidgetGateway`: `Future<void> init()`, `Future<void> setData(Snapshot?)`, `Stream<Uri> clickStream`, `Future<Uri?> initialUri()`. Decouples the service from the `home_widget` package so it is testable. |
| `lib/services/home_widget_gateway.dart` | create | `WidgetGateway` impl over `home_widget`: `setAppGroupId(env.appGroupId)`; `setData` saves `task` / `nextStep` / `snapshotId` (or clears them when `null`) then `updateWidget(iOSName: 'PauzWidget')`; exposes the package's widget-clicked stream + initial-launch URI. |
| `lib/services/widget_sync_service.dart` | create | Watches `allSnapshotsProvider`, derives `currentActiveSnapshot`, and calls `gateway.setData` only when the resolved snapshot id changes. Depends on `WidgetGateway` (testable). |
| `lib/providers/providers.dart` | modify | `widgetGatewayProvider` (`Provider<WidgetGateway>`); `widgetSyncControllerProvider` (`Provider<void>` that wires the service to `allSnapshotsProvider`, mirroring `syncControllerProvider`). |
| `lib/bootstrap.dart` | modify | Initialize the gateway, start the sync controller, and route taps: parse `pauz://snapshot/{id}` from `clickStream` + `initialUri()` and `router.go('/snapshot/{id}')` (mirrors the reminder `onTap` wiring). |
| `lib/app/env.dart` | modify | Add `final String appGroupId;` per flavor (`group.<bundleId>`). |
| `pubspec.yaml` | modify | Add `home_widget`. |

### Native side (user creates the Xcode target; this slice provides the files to drop in)

| File | Responsibility |
|------|----------------|
| `ios/PauzWidget/PauzWidget.swift` | `TimelineProvider` reading the App Group `UserDefaults(suiteName:)`; two views — `accessoryRectangular` (lock screen) and `systemSmall` (home); `.widgetURL(URL(string: "pauz://snapshot/\(id)"))`; static placeholder when no data. |
| `ios/PauzWidget/Info.plist` | Widget extension Info.plist; reads `$(APP_GROUP_ID)`. |
| `ios/PauzWidget/PauzWidget.entitlements` | `com.apple.security.application-groups` = `$(APP_GROUP_ID)`. |
| `ios/PauzWidget/Assets.xcassets` | Widget assets / accent + background colors. |
| `ios/Runner/Runner.entitlements` | Add `com.apple.security.application-groups` = `$(APP_GROUP_ID)`. |
| `ios/Flutter/{Dev,QC,Prod}.xcconfig` | Add `APP_GROUP_ID = group.$(PRODUCT_BUNDLE_IDENTIFIER)`. |

**User-performed Xcode steps (documented in the plan):** File → New → Target → Widget Extension named `PauzWidget`; enable the **App Groups** capability on both `Runner` and `PauzWidget` for all three build configs; select signing. The plan provides exact step-by-step instructions; the user confirmed they will do the target creation in Xcode.

## Data flow

`allSnapshotsProvider` (stream) → `widgetSyncControllerProvider` listens → `currentActiveSnapshot` → `WidgetGateway.setData(snapshot?)` → `home_widget` writes the App Group `UserDefaults` + triggers a WidgetKit timeline reload → `PauzWidget.swift` renders. Tapping the widget opens `pauz://snapshot/{id}`; `home_widget` surfaces it via `clickStream` / `initialUri()`; `bootstrap` routes it with `go_router`.

## App Group resolution

- Each flavor xcconfig defines `APP_GROUP_ID = group.$(PRODUCT_BUNDLE_IDENTIFIER)`.
- `Runner.entitlements` and `PauzWidget.entitlements` both reference `$(APP_GROUP_ID)` so the value follows the active flavor.
- Dart receives the same value through `Env.appGroupId` (set per flavor in `env.dart`) and passes it to `home_widget`'s `setAppGroupId`.
- The Swift widget reads the group id from its own Info.plist key (populated from `$(APP_GROUP_ID)`).

## Empty / placeholder state

When `currentActiveSnapshot` is `null`, `setData(null)` clears `task` / `nextStep` / `snapshotId`. The Swift `TimelineProvider` detects the absence of `task` and renders a static placeholder (app name) with no `widgetURL`, so tapping merely launches the app.

## Testing

- **Pure** (`currentActiveSnapshot`): returns the active snapshot with the max `createdAt`; ignores `resumed` snapshots; returns `null` for an empty list and for a list with no active snapshots; deterministic tie-break by `createdAt`.
- **`WidgetSyncService`** with a fake `WidgetGateway`: a new active snapshot → `setData` with that snapshot; an all-resumed/empty list → `setData(null)`; no redundant `setData` when the resolved id is unchanged.
- **Tap parsing**: `pauz://snapshot/{id}` → `/snapshot/{id}`; an unrelated/malformed URI is ignored (no navigation).
- **Native UI**: a manual verification checklist (lock screen + home screen render, tap deep-links, placeholder when empty, flavor isolation) — WidgetKit cannot be exercised in `flutter test`.
- CI gate stays green: `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`.

## Out of scope

- Android Glance widget.
- Background/timed widget refresh while the app is closed.
- `systemMedium` / `systemLarge` / `accessoryCircular` / `accessoryInline` families.
- Stats or per-tag content on the widget; widget configuration intent.
- A Settings toggle for the widget.
- 3C links/projects.

## Risks

- **App Group provisioning** requires the capability in each app id's provisioning profile (Apple Developer portal / automatic signing). Manual, user-side; cannot be automated here.
- **pbxproj fragility** is avoided by having the user create the target in Xcode (Xcode generates correct project entries) rather than hand-editing `project.pbxproj`.
- **No background refresh**: the widget can be stale until the app is next foregrounded. Accepted for MVP.
