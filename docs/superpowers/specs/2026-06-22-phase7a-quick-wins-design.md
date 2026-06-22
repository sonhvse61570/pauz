# Phase 7A — Quick Wins (Search, Edit, Link preview, Resume-from-notification)

**Date:** 2026-06-22
**Status:** Approved (design)
**Ships as:** v1.7.0
**Scope:** Four local/client-side retention features. No backend, no schema migration, no external credentials. The push "unresumed snapshot nudge" (7B) is designed separately and deferred until Firebase/APNs credentials are provisioned.

## Goal

Post-launch retention improvements that make Pauz trustworthy for daily use: find past snapshots, fix mistakes after capture, capture reference links with auto-filled titles, and resume an active snapshot straight from a reminder notification.

## Current state (verified in code)

- **Timeline** (`lib/features/timeline/timeline_screen.dart`) lists snapshots grouped by day with a horizontal **tag filter** (`tagFilterProvider`). No text search.
- **Repository** (`lib/data/repositories/snapshot_repository.dart`) has `create` and `markResumed` only — **no `update`**. Both enqueue a `sync_queue` op (`insert`/`update`) consumed by `SyncEngine` (last-write-wins).
- **`SnapshotForm`** (`lib/features/snapshot/widgets/snapshot_form.dart`) is create-only: no initial values; `_save()` emits only `task`/`progress`/`nextStep`. `SnapshotDraft` already carries `tags`/`links`/`projectId` but the form never populates them — **there is no links UI today** (the old 3C-links spec was never wired into the form).
- **Detail** (`lib/features/snapshot/snapshot_detail_screen.dart`) renders links read-only via `decodeLinks`/`launchUrlProvider`; no edit affordance.
- **Reminders**: `ReminderService.onAppPaused` schedules one interrupt reminder (payload `'/snapshot/create'`). `FlnReminderNotifier.schedule(...)` takes no actions. `reminderControllerProvider` wires `notifier.onTap = (payload) => router.go(payload)`. `onDidReceiveNotificationResponse` ignores `actionId`.
- **Router**: `routerProvider` → `buildRouter(isOnboardingDone)`. Routes include `/snapshot/:id`, `/snapshot/create`, `/snapshot/confirm`.
- **Deps**: no `http`/`dio`. `flutter_local_notifications: ^18.0.1` (supports notification actions).

## Decisions

### 1. Search (Timeline)
- **Local filter, no DB change.** Add a `searchQueryProvider` (`StateProvider<String>`/`NotifierProvider<String>`). Timeline filters the already-loaded `allSnapshotsProvider` list: case-insensitive `contains` over `task` + `progress` + `nextStep`, **composed with** the existing tag filter (search ∧ tag).
- **UX:** a search `TextField` pinned above the tag-chip row (clearable). Empty query → unchanged behavior. No results → existing `timelineEmpty` message.
- **Testability:** filtering is a pure function `searchSnapshots(List<Snapshot>, String query)` in `lib/features/timeline/` (unit-tested), mirroring the existing `filterByTag` pattern.

### 2. Edit snapshot
- **Repository:** add `SnapshotRepository.update({required String id, required String task, String? progress, String? nextStep, List<SnapshotLink> links})`. Reads the row, `copyWith` the fields + `updatedAt = now`, `updateSnapshotRow`, enqueue an `'update'` op (same path as `markResumed`). No-op if row missing.
- **Form refactor:** `SnapshotForm` gains an optional `SnapshotDraft? initial` and a `String saveLabel`. When `initial` is provided, controllers seed from it. `_save()` now also emits `links` (see feature 3). Create and edit share the form.
- **Entry point:** an edit icon (pencil) in the detail screen `AppBar`, shown only when `status == 'active'` (editing a resumed snapshot is out of scope). Route `/snapshot/:id/edit` → loads the snapshot, renders `SnapshotForm(initial: ..., onSave: ...)`, calls `repository.update`, pops back to detail.
- **Analytics:** track `snapshotEdited` (new `AnalyticsEvent`) with `link_count`.
- **Scope:** task/progress/nextStep + links only. **Not** tags/project (no form UI exists for them; out of scope).

### 3. Link preview (auto-fill title)
- **Links UI:** add a "Links" section to `SnapshotForm` — a dynamic list of `{label, url}` rows (label optional, url required) + "Add link" button + per-row remove, matching the old 3C-links design's input model. `_save()` builds the cleaned `List<SnapshotLink>` into the draft (drop empty-url rows; empty label → url string). This finally wires links into **both** create and edit.
- **Preview fetch:** add `http` dependency. A `LinkPreviewService.fetchTitle(Uri) -> String?` does a GET with a short timeout (~5s), parses the `<title>` from the HTML head, returns trimmed title or `null`. On a URL field losing focus (or an explicit "fetch" affordance), if the label is empty, prefill it with the fetched title; failure/timeout leaves the label empty (url is used as display label downstream). Mobile has no CORS, so client-side fetch is fine.
- **Testability:** fetch is behind an injectable `linkPreviewServiceProvider` (interface + fake), so the form widget test runs without network. Title parsing is a pure function `parseHtmlTitle(String html) -> String?` (unit-tested: title present / missing / whitespace / entities left as-is).
- **Safety:** only `http`/`https` schemes fetched; any other scheme skips preview.

### 4. Resume-from-notification
- **Notifier:** extend `ReminderNotifier.schedule(...)` to accept an optional `List<NotificationAction>` (a small app-level type `{id, title}`), mapped to `AndroidNotificationAction`/`DarwinNotificationAction` in `FlnReminderNotifier`. Requires registering a Darwin notification **category** with the actions at init.
- **Behavior:** `ReminderService.onAppPaused` gains the current active snapshot id (passed in by the lifecycle observer, which already has access to the snapshot stream). When an active snapshot exists, schedule the reminder with a **"Resume"** action whose routing target is `/snapshot/{id}`, plus the existing body-tap → `/snapshot/create`.
- **Routing:** `FlnReminderNotifier` forwards `(actionId, payload)`; `reminderControllerProvider` routes the `resume` action to `/snapshot/{id}` and body/`capture` to `/snapshot/create`. Cold-start launch via an action is handled through `getNotificationAppLaunchDetails` (already read at init) including `notificationResponse.actionId`.
- **Android 12+ note:** action buttons that open the app need no extra permission; the existing `POST_NOTIFICATIONS` flow is unchanged.

## Architecture / files

| File | Action | Responsibility |
|------|--------|----------------|
| `pubspec.yaml` | modify | Add `http`. |
| `lib/features/timeline/snapshot_search.dart` | add | Pure `searchSnapshots(list, query)`. |
| `lib/features/timeline/timeline_screen.dart` | modify | Search `TextField`; apply search ∧ tag filter. |
| `lib/providers/providers.dart` | modify | `searchQueryProvider`; `linkPreviewServiceProvider`; route `/snapshot/:id/edit`; reminder action routing; pass active-snapshot id into reminder. |
| `lib/data/repositories/snapshot_repository.dart` | modify | `update(...)`. |
| `lib/features/snapshot/widgets/snapshot_form.dart` | modify | `initial` + `saveLabel`; Links section; emit `links`. |
| `lib/features/snapshot/snapshot_edit_screen.dart` | add | Edit screen using `SnapshotForm`. |
| `lib/features/snapshot/snapshot_detail_screen.dart` | modify | Edit pencil in AppBar (active only). |
| `lib/services/link_preview_service.dart` | add | Interface + `http` impl + `FakeLinkPreviewService`; `parseHtmlTitle`. |
| `lib/services/reminder_notifier.dart` | modify | `NotificationAction` type; `schedule` accepts actions; `onTap` carries `actionId`. |
| `lib/services/fln_reminder_notifier.dart` | modify | Map actions; Darwin category; forward `actionId`. |
| `lib/services/reminder_service.dart` | modify | Accept active snapshot id; build Resume action. |
| `lib/services/analytics.dart` | modify | `snapshotEdited` event. |
| `lib/l10n/app_en.arb`, `app_vi.arb` (+ other locales as keys) | modify | `searchHint`, `editTitle`, `editSave`, `detailEdit`, `linkFetchTitle`, reminder action labels (`reminderResume`, `reminderCapture`), etc. |

## Testing

- **Unit:** `searchSnapshots` (match/no-match/empty/compose-with-tag); `parseHtmlTitle`; `SnapshotRepository.update` (updates fields + enqueues `'update'`; missing row no-ops); reminder action payload construction.
- **Widget:** form in edit mode seeds initial values and emits updated draft incl. links; link row with empty url dropped; preview fills empty label via `FakeLinkPreviewService`; timeline search field filters list; detail shows Edit only when active.
- **Gate:** `dart format`, `flutter analyze`, `flutter test` clean before each commit. Android build sanity (`assembleDevDebug`).

## Out of scope

- Push "unresumed snapshot nudge" (Phase 7B — separate spec; needs Firebase/APNs).
- Tags/project pickers in the form.
- Editing resumed snapshots; deleting snapshots.
- Rich link previews (images/descriptions) — title only.

## Branch & release

- Branch `feature/phase-7a-quick-wins` off `develop`. The pending **Android widget contrast fix** (uncommitted in the working tree) rides along in this branch as its own commit, shipping in v1.7.0.
- Gitflow: feature → `develop` (PR) → `release/1.7.0` (bump to `1.7.0+7`) → `main` (PR) → tag `v1.7.0` (triggers release workflow) → back-merge to `develop`.
- Constraints: no co-author trailer; all artifacts in English; format/analyze/test clean per commit.
