# Phase 3A — Interrupt Reminders Design

**Date:** 2026-06-21
**Status:** Approved
**Scope:** Local-notification reminders that nudge the user to capture a snapshot after they get interrupted. First sub-project of Phase 3 (Week 3). The lock-screen widget (3D) and other Phase 3 slices are separate specs.

## Goal

Habit formation: when the user has been working in the app's foreground for a while and then leaves (an interruption), schedule a local notification a couple of minutes later reminding them to snapshot their context — unless they already did. Capped at 2 per day and toggleable in Settings.

## Trigger model

Per the product doc (`docs/core/06-feature-notes.md`): foreground-duration based.

- A lifecycle observer records the timestamp when the app **resumes** (enters foreground).
- When the app is **paused** (enters background), it computes `activeForeground = now − resumedAt`.
- If reminders are enabled, OS permission is granted, `activeForeground ≥ THRESHOLD`, and fewer than `DAILY_CAP` reminders have fired today, it schedules a notification `DELAY` from now.
- The pending reminder is **cancelled** when the user creates a new snapshot before it fires.

This model can rarely fire for a quick-capture session; that trade-off was accepted to match the documented design.

### Parameters (constants)

| Name | Value |
|------|-------|
| `THRESHOLD` (foreground active) | 25 minutes |
| `DELAY` (after pause) | 2 minutes |
| `DAILY_CAP` | 2 per calendar day |
| Settings toggle default | ON (only fires once OS permission is granted) |

## Architecture

Mirrors the project's tested pattern (pure logic + interface + fake, as with `SyncEngine` + `SnapshotRemote`/`FakeSnapshotRemote`).

| File | Action | Responsibility |
|------|--------|----------------|
| `lib/services/reminder_policy.dart` | create | **Pure.** `ReminderPolicy.shouldSchedule({activeForeground, enabled, permissionGranted, todayCount})` and the day-rollover counter logic. No I/O. |
| `lib/services/notifier.dart` | create | Abstract `Notifier` (`schedule`, `cancel`, `requestPermission`, `hasPermission`) + `FakeNotifier` recording calls, for tests. |
| `lib/services/fln_notifier.dart` | create | Real `Notifier` wrapping `flutter_local_notifications` + `timezone`. Thin; not unit-tested. |
| `lib/services/reminder_service.dart` | create | Composes policy + notifier + Hive box. `onAppPaused(Duration activeForeground)`, `onSnapshotCreated()`, `setEnabled(bool)`, `isEnabled`. Owns the daily-count state. |
| `lib/providers/providers.dart` | modify | Add `notifierProvider`, `reminderServiceProvider`, and `reminderControllerProvider` — a lifecycle observer (tracks resume timestamp, calls `onAppPaused`) plus snapshot-created cancellation. Patterned on the existing `_SyncLifecycleObserver` / `syncControllerProvider`. |
| `lib/features/settings/settings_screen.dart` | modify | A `SwitchListTile` "Reminders" bound to the Hive flag; enabling requests OS notification permission. |
| `lib/l10n/app_en.arb`, `app_vi.arb` | modify | Notification title/body + the Settings label/subtitle, en + vi. |
| `pubspec.yaml` | modify | Add `flutter_local_notifications` and `timezone`. |
| `android/app/src/main/AndroidManifest.xml` | modify | `POST_NOTIFICATIONS` permission; scheduled-notification receivers per plugin docs. |

## State (Hive `settings` box, `Box<String>`)

Reuses the existing box from `settingsBoxProvider`.

| Key | Meaning |
|-----|---------|
| `reminders_enabled` | `"true"` / `"false"` (absent → default ON) |
| `reminder_count_date` | `YYYY-MM-DD` of the counter below |
| `reminder_count` | reminders **scheduled** on that date (resets when the date changes). A reminder later cancelled by a snapshot still counts toward the cap — the counter tracks scheduling attempts, not deliveries, to keep the spam-guard simple. |

## Permission flow

iOS and Android 13+ require runtime notification permission.

- Requested when the user enables the toggle in Settings (explicit action), and once on first app launch when reminders are enabled and permission is still undetermined.
- If denied, the toggle stays visible with a subtitle hint that notifications are blocked at the OS level; nothing is scheduled.

## Cancellation & cap

- **Cancel:** when `SnapshotRepository.insertSnapshot` succeeds, the controller calls `reminderService.onSnapshotCreated()`, which cancels any pending reminder (fixed notification id).
- **Cap:** `onAppPaused` increments `reminder_count` for today when it schedules; if the stored date differs from today, the count resets to 0 first. No scheduling once the count reaches `DAILY_CAP`.

## Tap action

Tapping the notification deep-links into snapshot creation. The notification payload is the route `'/snapshot/create'`; the tap handler routes there via the app router (using a global navigator key already used by `go_router`).

## Localization

Notification copy is resolved at **schedule time** (the app is in the foreground transitioning to paused, so the locale is known). The service is given the localized title/body by the controller, which loads them for the active locale via `AppLocalizations.delegate.load(locale)` (locale code read from the `settings` box, as the existing locale controller does).

## Out of scope

- Lock-screen widget and `pauz://snapshot/:id` (Phase 3D).
- Scheduled fixed-time reminders, A/B message variants (post-launch, per the product doc).
- Stats v2 and Links/Projects UI (separate Phase 3 specs).

## Testing

- `ReminderPolicy`: unit tests for the schedule decision across each gate (disabled, no permission, below threshold, at cap) and the day-rollover reset.
- `ReminderService` with `FakeNotifier`: schedules when all gates pass; respects the cap; `onSnapshotCreated` cancels; counter persists/rolls over via an in-memory Hive box.
- `FlnNotifier` and the lifecycle wiring are exercised manually, not unit-tested.
