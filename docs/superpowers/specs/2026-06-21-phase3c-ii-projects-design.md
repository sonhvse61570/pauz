# Phase 3C-ii — Projects (with sync) Design

**Date:** 2026-06-21
**Status:** Approved
**Scope:** Group snapshots into user-defined Projects (name + colour), with create/rename/delete, assignment, a project filter, and full multi-device sync — mirroring the existing snapshot sync. Second half of Phase 3C; builds on 3C-i (links).

## Goal

Let a user organise snapshots by project (e.g. "Pauz App", "Client X"): manage a list of projects, assign a snapshot to one when capturing it, see the project on the detail screen, filter the timeline by project, and have projects sync across devices like snapshots do.

## Current state (verified)

- `snapshots.projectId` (nullable text) already exists locally; the Supabase `projects` table (id, user_id, name, color default `#534AB7`, created_at) exists from Phase 2 — but it has **no `updated_at`** and there is no local `Projects` table, no projects UI, and no project sync.
- `SyncQueue` already has a `table_name` column (`syncTableName`), but `SyncEngine.pushPending()` ignores it and treats every op as a snapshot.
- `SyncEngine` holds a single `SnapshotRemote` and a single watermark (`sync_watermark` in the Hive settings box).
- Local DB `schemaVersion = 1` with no `MigrationStrategy`.
- The filter pattern to mirror: `tagFilterProvider` (`NotifierProvider<TagFilterNotifier, String?>`).

## Decisions

- **Delete behaviour:** deleting a project sets the affected snapshots' `projectId` to null (matches the remote FK `project_id ... on delete set null`). Locally those snapshots are updated + enqueued so the change syncs.
- **Colour:** chosen from a small fixed palette; default `#534AB7`.
- **Push routing:** `pushPending` routes each queued op by its `table_name` to the right remote. Queue order (oldest-first) naturally pushes a project before any snapshot that references it, so the remote FK is satisfied without special ordering.
- **Pull:** projects use their own watermark (`projects_watermark`); `syncNow` pulls projects before snapshots. Local snapshots have no FK on `projectId`, so local apply order is unconstrained.
- **Identity:** projects are stamped with the same resolved user id as snapshots (`currentUserIdResolverProvider`). Re-stamp on login is out of scope for this spec (projects created while logged out keep the device id until a later enhancement) — call it out as a known limitation.

## Architecture

### A. Local data (`lib/data/local/`)

| Unit | Responsibility |
|------|----------------|
| `Projects` table (`database.dart`) | id (text, pk), userId, name, color, createdAt (int), updatedAt (int), isSynced (bool, default false). |
| `MigrationStrategy` (`database.dart`) | `schemaVersion = 2`; `onCreate` creates all tables; `onUpgrade` from 1→2 creates the `Projects` table. |
| DB methods (`database.dart`) | `insertProject`, `updateProject`, `deleteProject`, `watchProjects()`, `getProjectById`, `upsertProjectFromRemote`, `markProjectSynced`, and `clearSnapshotsProject(projectId)` (set `projectId` null + bump `updatedAt` for affected snapshots). |

### B. Remote + sync

| Unit | Responsibility |
|------|----------------|
| `supabase/migrations/0002_projects_updated_at.sql` | `alter table projects add column if not exists updated_at timestamptz default now();` + an `update`-trigger that bumps it (mirroring snapshots). Applied to both Supabase projects (dev/qc + prod). |
| `lib/data/remote/project_remote.dart` | `RemoteProject` record; abstract `ProjectRemote` (`upsert`, `deleteById`, `fetchUpdatedSince(watermark, userId)`); `FakeProjectRemote` for tests. |
| `lib/data/remote/supabase_project_remote.dart` | `SupabaseProjectRemote` — real impl; millis↔ISO UTC for timestamps. |
| `SyncEngine` (`lib/services/sync_engine.dart`, modified) | Add a `ProjectRemote` dependency. `pushPending` switches on `op.syncTableName`: `'projects'` → project upsert/delete, else snapshot (current behaviour). Add `pullProjectsSince(userId)` with a `projects_watermark`. `syncNow` = push, then pull projects, then pull snapshots. |

### C. Repository + UI

| Unit | Responsibility |
|------|----------------|
| `lib/data/repositories/project_repository.dart` | `create({name, color})`, `rename(id, name)`, `delete(id)`, `watchAll()`. Stamps `userId` via the resolver; enqueues `SyncQueue` ops with `syncTableName: 'projects'`. `delete` also calls `clearSnapshotsProject(id)` and enqueues snapshot-update ops for the affected rows. |
| `lib/features/projects/projects_screen.dart` | `/projects` route — list projects, create (name + colour), rename, delete (with confirm). Reached from Settings. |
| `lib/features/projects/project_picker.dart` | A picker used in the snapshot create form to assign a project (or "None"). |
| `snapshot_form.dart` + `snapshot_create_screen.dart` (modified) | `SnapshotDraft` gains `String? projectId`; the form shows the picker; the create screen passes `projectId` to `create(...)`. |
| `snapshot_detail_screen.dart` (modified) | Show the assigned project (name + colour chip) when set. |
| `projectFilterProvider` + timeline (modified) | A `NotifierProvider<ProjectFilterNotifier, String?>` mirroring `tagFilterProvider`; the timeline filters by selected project. |
| providers (`providers.dart`, modified) | `projectRemoteProvider`, `projectRepositoryProvider`, `projectsProvider` (watch), wire `SyncEngine` with the project remote. |
| `lib/l10n/*.arb` | Strings for the projects screen, picker, filter, detail label (en + vi). |

## Data flow

Create project → `ProjectRepository.create` → local `Projects` row + `SyncQueue('projects','insert')`. `syncNow` → `pushPending` routes project ops to `ProjectRemote`; `pullProjectsSince` applies remote projects via `upsertProjectFromRemote`. Assigning a snapshot stores `projectId` on the snapshot (synced through the existing snapshot path). Deleting a project nulls the snapshots' `projectId` locally + enqueues their updates, and pushes a project delete (remote FK nulls them server-side).

## Testing

- `ProjectRepository`: create/rename/delete with an in-memory DB; delete nulls affected snapshots + enqueues both the project delete and the snapshot updates.
- Migration: open a v1 DB, upgrade to v2, assert the `Projects` table exists and is usable.
- `SyncEngine`: `pushPending` routes a `'projects'` op to the `FakeProjectRemote` and a `'snapshots'` op to the `FakeSnapshotRemote`; `pullProjectsSince` inserts remote projects and advances `projects_watermark`; project pull respects last-write-wins.
- Widget: projects screen (create/rename/delete), project picker in the form, timeline project filter.

## Out of scope

- Re-stamping device-id projects to the auth id on login (snapshots already do this; projects can follow in a later pass).
- Per-project stats; project archiving; sharing projects between users.
