# Phase 3C-i — Snapshot Links Design

**Date:** 2026-06-21
**Status:** Approved
**Scope:** Capture reference links on a snapshot at creation time, and view + open them on the detail screen. First half of Phase 3C (Links & Projects); the Projects half is a separate, later spec.

## Goal

Let a user attach reference links (e.g. a GitHub PR, a Jira ticket, a Notion page) to a snapshot while capturing it, then tap those links on the detail screen to open them in the relevant app/browser.

## Current state

- `SnapshotLink {String label, String url}` plus `encodeLinks` / `decodeLinks` already exist (`lib/data/local/converters.dart`).
- The `snapshots.links` column exists and `SnapshotRepository.create(... List<SnapshotLink> links = const [])` already accepts links — but the create screen does not pass any, and no UI captures or shows them.
- `SnapshotForm` (`lib/features/snapshot/widgets/snapshot_form.dart`) builds a `SnapshotDraft {task, progress?, nextStep?, tags}` and calls `onSave`.
- The detail screen (`lib/features/snapshot/snapshot_detail_screen.dart`) does not render links.
- `url_launcher` is not a dependency.

## Decisions

- **Input UX:** inline rows in the create form — each row a `label` field + a `url` field + a remove button, with an "Add link" button below. No dialogs.
- **Validation:** `url` is required to keep a row; `label` is optional. On save, rows with an empty (trimmed) url are dropped. When a kept row has an empty label, the url string is used as its display label.
- **Opening:** tapping a link on the detail screen opens it via `url_launcher` in an external application. A failed launch shows a snackbar (`linkOpenError`).
- **Testability:** the launch call is wrapped behind an injectable `launchUrlProvider` (`Future<bool> Function(Uri)`), defaulting to `url_launcher`, so the detail screen can be widget-tested with a fake launcher (no platform channel). Mirrors the project's interface-and-fake pattern.
- **Out of scope:** editing/removing links on an already-created snapshot; the Projects half of 3C.

## Architecture / files

| File | Action | Responsibility |
|------|--------|----------------|
| `pubspec.yaml` | modify | Add `url_launcher`. |
| `android/app/src/main/AndroidManifest.xml` | modify | Add a `<queries>` element for the `http`/`https` `ACTION_VIEW` intent (required for `canLaunchUrl`/`launchUrl` on Android 11+). |
| `lib/features/snapshot/widgets/snapshot_form.dart` | modify | Add `List<SnapshotLink> links` to `SnapshotDraft`. Add a "Links" section: a stateful list of `{label, url}` text-field rows with per-row remove and an "Add link" button. On save, build the cleaned `List<SnapshotLink>` (drop empty-url rows; empty label → url) into the draft. |
| `lib/features/snapshot/snapshot_create_screen.dart` | modify | Pass `links: d.links` into `SnapshotRepository.create(...)`. |
| `lib/providers/providers.dart` | modify | Add `launchUrlProvider` (`Provider<Future<bool> Function(Uri)>`) defaulting to `(uri) => launchUrl(uri, mode: LaunchMode.externalApplication)`. |
| `lib/features/snapshot/snapshot_detail_screen.dart` | modify | If the snapshot has links (`decodeLinks(snapshot.links)`), render a "Links" section of tappable tiles (link icon + label-or-url); tap calls `launchUrlProvider`; a `false`/throw result shows the `linkOpenError` snackbar. |
| `lib/l10n/app_en.arb`, `app_vi.arb` | modify | `createLinks`, `createAddLink`, `linkLabelHint`, `linkUrlHint`, `detailLinks`, `linkOpenError` (en + vi). |

## Data flow

Create form rows → on save, cleaned `List<SnapshotLink>` in `SnapshotDraft.links` → create screen → `SnapshotRepository.create(links: ...)` → `encodeLinks` into the `snapshots.links` column (existing path). Detail screen → `decodeLinks(snapshot.links)` → tiles → tap → `launchUrlProvider(Uri.parse(url))`.

## Testing

- **Form widget test:** add a link row, type a label + url, save → `SnapshotDraft.links` contains the `SnapshotLink`; a row left with an empty url is dropped; an empty-label row keeps the url as its label.
- **Detail widget test:** seed a snapshot whose `links` decode to two `SnapshotLink`s; assert two tiles render; tapping one calls the overridden `launchUrlProvider` with the expected `Uri`; when the fake launcher returns `false`, the `linkOpenError` snackbar appears.
- `url_launcher`'s real platform call is exercised manually, not unit-tested.

## Out of scope

- Projects (Phase 3C Part B): local Projects table, CRUD, assignment, filtering, sync.
- Editing links after a snapshot is created; link previews / auto-fetched titles.
