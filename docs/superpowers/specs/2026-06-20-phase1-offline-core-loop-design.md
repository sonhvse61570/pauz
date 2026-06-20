# Phase 1 — Offline Core Loop — Design Spec

**Date:** 2026-06-20
**Status:** Approved (brainstorming → ready for implementation plan)
**Scope:** First build slice of Pauz. Foundation + the create/view/resume snapshot loop, fully offline. No auth, no Supabase, no widget.

Related docs: [`00-overview`](../../core/00-overview.md), [`02-technical-decisions`](../../core/02-technical-decisions.md), [`03-data-model`](../../core/03-data-model.md), [`05-frontend-structure`](../../core/05-frontend-structure.md), [`08-build-plan`](../../core/08-build-plan.md) (Week 1).

---

## 1. Goal & Non-Goals

**Goal:** A user can create a snapshot (3 fields + tags), see it on Home and in Timeline, open it, and resume — all working with no network, no account. The data and theme foundations (Drift, flavors, i18n, light/dark theme, routing) are in place so later phases plug in without retrofits.

**Success criteria:**
- Create → Confirm → Home → open → Resume works end-to-end offline.
- Home shows two computed stat cards (focus today, interrupts).
- Timeline lists snapshots grouped by date with a tag filter.
- App runs under the `dev` flavor; light + dark themes follow the OS setting.
- No hardcoded user-facing strings (all via ARB, `en` + `vi`).
- `flutter test` green: logic is TDD-covered, forms are widget-tested.

**Non-goals (later phases):** authentication / Supabase sync (Phase 2), lock-screen widget + reminders (Phase 3), full Stats screen + AI summary + analytics (Phase 4), onboarding, Settings screen, paywall, account deletion (Phase 5). Golden/RTL tests deferred.

---

## 2. Key Decisions (from brainstorming)

| Decision | Choice | Rationale |
|---|---|---|
| Slice | Offline core loop (Week 1) | Validate the core habit before adding cloud complexity. |
| Offline identity | **Local device-user UUID** in Hive; every snapshot stamped with it. | Keeps the `user_id` column non-null and the schema stable. Phase 2 login re-stamps local rows to the real `auth.uid()` before first sync — no migration. |
| Screens | **5**: Home, Create, Confirm, Detail/Resume, Timeline | Matches build-plan Week 1. Stats/Settings appear as nav placeholders only. |
| Data-layer seam | **Approach A — sync-ready schema, no engine** | Build `isSynced` + `SyncQueue` now (inert); repository enqueues on every mutation. Phase 2 drops in a `SyncEngine` with zero schema migration and a stable repository surface. |
| Testing | **TDD on logic, widget-test forms** | Test-first for repository, stats, serialization, grouping; widget tests for the form + tag picker. Golden/RTL deferred. |
| Theme | **Light + dark, follow system** (`ThemeMode.system`) | Both mockup variants exist; manual toggle deferred to Settings (later phase). |

---

## 3. Architecture

Dependencies point downward only:

```
Screens (features/*)  ──┐
                        ├─► Riverpod providers ──► SnapshotRepository ──► Drift DB
shared/widgets ─────────┘                                            └──► SyncQueue (inert)
app/ (router, theme, env)            Hive (device-user id, locale)
```

- **Drift is the single reactive source of truth.** Screens watch Drift streams via Riverpod `StreamProvider`s; there is no intermediate cache.
- **Pure functions** (`TodayStats.compute`, date grouping, JSON serialization) live outside providers so they are trivially unit-testable.
- **Repository is the stable seam.** Its public method surface does not change when Phase 2 adds sync; only an internal queue-drainer appears.

### 3.1 Foundation

- **Flavors (dev/qc/prod):** generated with `flutter_flavorizr`. Entry points `main_dev.dart` / `main_qc.dart` / `main_prod.dart`, each calling a shared `bootstrap(env)`.
- **`app/env.dart`:** Phase 1 holds only `flavor`, `appName`, `bannerColor`. dev/qc show a debug banner; prod does not. Supabase URL/key fields are added in Phase 2.
- **Routing (`app/router.dart`, go_router):** a `StatefulShellRoute` hosts the 4-tab bottom nav (Home / Timeline / Stats / Settings). Stats and Settings route to simple "Coming soon" placeholders so the bar matches the mockup. Create → Confirm and Detail are pushed routes above the shell. The `pauz://snapshot/:id` deep-link route is defined now but only exercised by the widget in Phase 3.
- **Theme (`app/theme.dart`):** `lightTheme` + `darkTheme` from mockup tokens; `MaterialApp.router` uses `ThemeMode.system`.
- **i18n:** `gen-l10n` (`generate: true`), `app_en.arb` (template) + `app_vi.arb`. Every user-facing string goes through ARB from the first screen.

### 3.2 Folder structure (Phase 1 subset of `05-frontend-structure.md`)

```
lib/
├── main_dev.dart / main_qc.dart / main_prod.dart
├── bootstrap.dart
├── app/            router.dart · env.dart · theme.dart
├── features/
│   ├── home/       home_screen.dart
│   ├── snapshot/   snapshot_create_screen.dart · snapshot_confirm_screen.dart
│   │               snapshot_detail_screen.dart · widgets/{snapshot_form,tag_picker}.dart
│   └── timeline/   timeline_screen.dart
├── l10n/           app_en.arb · app_vi.arb
├── data/
│   ├── local/      database.dart · device_user.dart
│   └── repositories/ snapshot_repository.dart
├── providers/      snapshot_provider.dart · stats_provider.dart · locale_provider.dart
└── shared/
    ├── widgets/    snapshot_card.dart · stat_card.dart
    └── extensions/ datetime_ext.dart
```

Auth/onboarding/stats/settings folders are not created until their phases.

---

## 4. Data Layer

### 4.1 Drift schema (`data/local/database.dart`)

Per [`03-data-model.md`](../../core/03-data-model.md):

**`Snapshots`**: `id` (text PK, UUID), `userId` (text — device-user UUID), `projectId` (nullable), `task` (required), `progress`/`nextStep` (nullable), `tags` (text, JSON array), `links` (text, JSON array), `status` (`active`/`resumed`/`archived`, default `active`), `createdAt`/`updatedAt` (int millis), `resumedAt` (nullable int), `isSynced` (bool, default false).

**`SyncQueue`**: `id` (autoincrement), `operation` (`insert`/`update`/`delete`), `tableName`, `rowId`, `payload` (JSON), `createdAt`. Built now, **inert** — rows accumulate; nothing drains them until Phase 2.

**Queries:** `watchRecentSnapshots({limit})` (stream, `createdAt desc`), `watchAllSnapshots()` (Timeline), `watchSnapshotById(id)`, plus `insertSnapshot`, `updateSnapshot`, `deleteSnapshot`.

### 4.2 Device-user identity (`data/local/device_user.dart`)

On first launch, generate a UUID, persist in Hive under `device_user_id`. Exposed via `deviceUserIdProvider`. Every snapshot is stamped with it.

> **Phase 2 obligation (not built now):** first login must re-stamp all local snapshot rows from the device-user UUID to the real `auth.uid()` before the first sync push.

### 4.3 Repository (`data/repositories/snapshot_repository.dart`)

Single class — the Approach A seam:

- `create(draft)` → generate UUID + `createdAt`/`updatedAt`, stamp `userId`, `db.insertSnapshot`, enqueue a `SyncQueue` insert row.
- `markResumed(id)` → `status='resumed'`, `resumedAt=now`, `updatedAt=now`, enqueue update.
- `update(...)` / `delete(id)` → local write then enqueue.
- Reads exposed as Drift streams (no caching).
- Pure `tags`/`links` ↔ JSON serialization helpers, isolated and unit-tested; malformed input returns an empty list and logs, never throws into the UI.

---

## 5. State Layer (Riverpod)

- `databaseProvider` — singleton Drift instance.
- `snapshotRepositoryProvider` — wraps the DB.
- `recentSnapshotsProvider` (`StreamProvider.autoDispose`) — Home recent list.
- `timelineSnapshotsProvider` (`StreamProvider.autoDispose`) — all snapshots; a pure grouper produces date sections; an optional tag filter is held in a `StateProvider`.
- `snapshotByIdProvider.family` — Detail/Resume.
- `todayStatsProvider` — derives `focusTime`, `interruptCount`, `avgInterrupt` via pure `TodayStats.compute()`.
- `localeProvider` — runtime language switch persisted in Hive (plumbed now; picker UI lands later).

**Write flow:** `submit → repository.create → Drift insert → stream auto-updates UI → router.go('/snapshot/confirm')`. The `widgetBridge.update()` step from the frontend doc is omitted this phase (Phase 3).

---

## 6. Screens & Navigation

All five screens pixel-matched to the mockup in `design/project/Pauz Screens.dc.html`, both themes, strings from ARB.

| Screen | Route | Notes |
|---|---|---|
| **Home** | `/` | Greeting + date, two stat cards (`todayStatsProvider`), "Snapshot now" CTA → create, "Recent" `snapshot_card` list (tap → detail). Empty state when no snapshots. |
| **Create** | `/snapshot/create` | `snapshot_form`: 3 fields (`task` required, others optional), 30s countdown chip (signal only — stops at 0:00, never blocks save), `tag_picker`, "Save" → `repository.create` → confirm. "Cancel" pops. |
| **Confirm** | `/snapshot/confirm` | Green check, read-only recap of 3 fields, static lock-screen widget hint, "Done" → `/` (clears create/confirm stack). |
| **Detail / Resume** | `/snapshot/:id` | Large task title, "Paused X min ago" (from `createdAt`), muted "Where you left off", emphasized "Next step" hero, green "Start working" → `markResumed(id)` then pop home. Links displayed (tappable in a later phase). "Snapshot not found" state for a bad/missing id. |
| **Timeline** | `/timeline` | All snapshots grouped by date (Today / Yesterday / explicit date); `snapshot_card`s; tag filter row drives a `StateProvider`. **No mockup — design extrapolated from the Home recent-card style.** |

Navigation: `StatefulShellRoute` hosts Home/Timeline/Stats(placeholder)/Settings(placeholder). Create→Confirm and Detail pushed above the shell. `/snapshot/:id` deep-link route defined; widget-triggered only in Phase 3.

---

## 7. Error Handling & Edge Cases

- **Empty states:** Home recent list, Timeline, and stat cards (zero → "0" / friendly prompt, never blank).
- **Validation:** Save disabled until trimmed `task` is non-empty; `progress`/`nextStep` optional.
- **DB write failure:** wrapped; on failure show a SnackBar and stay on the form — no navigation, no data loss.
- **Malformed JSON** in `tags`/`links`: serialization returns empty list + logs, never throws into UI.
- **Bad deep-link id:** Detail shows "Snapshot not found" + back-to-home.
- **30s timer at 0:00:** stops, styles as elapsed; saving available before/at/after zero.

---

## 8. Testing Strategy

**Test-first (red → green):**
- `TodayStats.compute()` — focus time across consecutive snapshots, interrupt count, avg; edges: zero / single / all-resumed.
- Tag/link JSON round-trips incl. malformed-input fallback.
- Date grouping (Today / Yesterday / older), day-boundary + local-timezone correctness.
- `SnapshotRepository` against in-memory Drift: `create` stamps id/timestamps/userId and enqueues a SyncQueue row; `markResumed` sets status + `resumedAt`; read streams update.

**Widget tests:**
- `snapshot_form` — required-field gating, text entry, tag selection.
- `tag_picker` — select/deselect reflects state.

**Out of scope (flagged):** golden tests, RTL goldens, full-screen integration tests — later phases.

**Gate:** `flutter test` green. In-memory Drift for fast, hermetic repository tests.

---

## 9. Dependencies

Phase 1 dependency set (Supabase/dio/widget/analytics packages intentionally excluded until their phases):

```
flutter_localizations (sdk) · intl · cupertino_icons
go_router
flutter_riverpod · riverpod_annotation
drift · sqlite3_flutter_libs · path_provider · path · hive_flutter
uuid

dev: flutter_test · flutter_lints · drift_dev · build_runner ·
     riverpod_generator · custom_lint · riverpod_lint · flutter_flavorizr
```

> The current `pubspec.yaml` already lists `supabase_flutter`, `dio`, `home_widget`, `flutter_local_notifications`, `connectivity_plus`. The implementation plan should reconcile to the Phase 1 set above (either trim them or leave them unused; trimming keeps the phase boundary clean). `generate: true` enables gen-l10n. `analysis_options.yaml` enables the `custom_lint` plugin and excludes `*.g.dart` + generated l10n.

---

## 10. Phase Boundary Checklist (what Phase 2 picks up)

- Add Supabase URL/key to `env.dart`; add `supabase_flutter` + `dio`.
- Re-stamp local snapshot `userId`s to `auth.uid()` on first login.
- Implement `SyncEngine` to drain `SyncQueue` (last-write-wins on `updated_at`).
- Build Auth screen (Google + Apple) + `authProvider`.
- Flip `isSynced` as rows confirm to remote.
