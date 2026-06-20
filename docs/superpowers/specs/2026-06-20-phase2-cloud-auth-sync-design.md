# Phase 2 — Cloud, Auth & Sync — Design Spec

**Date:** 2026-06-20
**Status:** Approved (brainstorming → ready for implementation plan)
**Scope:** Second build slice of Pauz. Supabase backend, Google/Apple auth (anonymous-first), multi-device sync, device-user re-stamp, and full iOS 3-scheme flavors. Builds on Phase 1 (offline core loop).

Related docs: [`03-data-model`](../../core/03-data-model.md), [`04-backend`](../../core/04-backend.md), [`06-feature-notes`](../../core/06-feature-notes.md), [`11-environments`](../../core/11-environments.md), [`08-build-plan`](../../core/08-build-plan.md) (Week 2). Builds on [Phase 1 spec](2026-06-20-phase1-offline-core-loop-design.md).

---

## 1. Goal & Non-Goals

**Goal:** A user can keep using Pauz fully offline (as in Phase 1), then sign in with Google or Apple to claim their data and sync it across devices. Backend schema/RLS/auth live in Supabase; the local device-user data re-stamps to the real account on first login; snapshots push and pull with last-write-wins.

**Success criteria:**
- App still launches straight to Home and captures snapshots offline with no account (Phase 1 behavior preserved).
- Google/Apple sign-in works via Supabase OAuth (`pauz://login-callback`); `profiles` row auto-created.
- On first login, local device-user snapshots re-stamp to `auth.uid()` and push to Supabase (one-shot, idempotent).
- Snapshots sync across devices: push on write/reconnect, pull on connect + app-resume, last-write-wins on `updated_at`.
- Sign-out returns the app to offline/device-user behavior without wiping local data.
- 3 iOS schemes (dev/qc/prod) with distinct bundle IDs + `pauz://` URL scheme registered.
- Logic is TDD-covered against a local Supabase stack; `flutter test` green. Real OAuth + iOS scheme builds are user-verified with documented steps.

**Non-goals (later phases):** lock-screen widget + reminders (P3), Stats screen + AI summary edge function (P4), projects CRUD UI, Supabase Realtime, onboarding, account deletion/data export/compliance (P5), monetization. No golden/RTL tests this slice.

---

## 2. Key Decisions (from brainstorming)

| Decision | Choice | Rationale |
|---|---|---|
| Slice size | **Full Phase 2 in one spec** (backend + auth + sync + iOS flavors) | User opted in; provisions OAuth credentials. |
| Auth model | **Anonymous-first; sign in to sync** | Preserves Phase 1's at-the-moment-of-interruption offline ethos; reuses the device-user UUID + re-stamp hook already in code. No redirect-gate. |
| Sync pull | **Pull on connect + app-resume**, watermark-based, last-write-wins | Simple, robust, cheap for a single-user/low-concurrency app; a few seconds' staleness is acceptable. Realtime deferred. |
| iOS flavors | **Full 3-scheme (dev/qc/prod) now** | Completes deferred Phase 1 work; distinct bundle IDs per env for OAuth clients, per `11-environments.md`. |
| Sync integration | **Separate `SyncEngine` service** | Honors the Phase 1 repository seam (it already enqueues); keeps network concerns isolated and testable. |
| Dev backend | **Local Supabase stack + versioned migrations** | Docker + Supabase CLI available; build & verify locally with zero provisioning. User applies the same migrations to hosted projects. |

---

## 3. Architecture

Phase 2 adds the cloud half of the Phase 1 diagram. Drift remains the single reactive source of truth for the UI; the `SyncEngine` mediates Drift ↔ Supabase in the background.

```
Screens ─► Riverpod providers ─► SnapshotRepository ─► Drift ◄─┐
                                         │ (enqueues)           │
                                         ▼                      │
                                    SyncQueue ──► SyncEngine ───┤ push/pull (last-write-wins)
authProvider (session) ────────────────────────────► │         │
                                                      ▼         │
                                              Supabase (Postgres + RLS + OAuth)
```

- **Identity** is read at write-time: `currentUserId = session?.user.id ?? deviceUserId`. Logged out → device UUID (offline, no sync). Logged in → `auth.uid()` (sync active).
- **SyncEngine** starts when `authProvider` has a session, stops when it's null.
- Repository write path is **unchanged** from Phase 1 — it stamps `currentUserId` and enqueues; the engine consumes the queue.

---

## 4. Backend & Environment

### 4.1 Supabase project topology
Per `11-environments.md`: dev+qc share one project, prod separate (2 hosted projects, fits free tier). Development uses a **local** stack.

- `supabase init` → commit `supabase/config.toml` + `supabase/migrations/`.
- `supabase start` (Docker) for the local dev/test loop.
- User provisions the two hosted projects and runs `supabase db push` to apply the same migrations.

### 4.2 Schema (migration files)
From `03-data-model.md`, as versioned SQL migrations:
- `profiles` (id → auth.users, display_name, locale, reminder_enabled, created_at; `is_pro`/`monthly_count` kept dormant).
- `projects` (id, user_id, name, color, created_at).
- `snapshots` (id, user_id, project_id, task, progress, next_step, tags text[], links jsonb, status, created_at, updated_at, resumed_at) + index `(user_id, created_at desc)`.
- **RLS** on all three: `auth.uid() = user_id` for select/insert/update/delete (profiles keyed by `id`).
- **Triggers:** `handle_new_user` (auto-create `profiles` on `auth.users` insert) and `update_updated_at` (bump `updated_at` on snapshot update).

> The Drift local schema already matches (built sync-ready in Phase 1). Tags are `text[]` remotely / JSON string locally; links `jsonb` remotely / JSON string locally — the remote service maps between them.

### 4.3 App env config
- `lib/app/env.dart` gains `supabaseUrl` + `supabaseAnonKey`, sourced via `--dart-define-from-file=env/<flavor>.json` (dev+qc → shared keys, prod → prod keys).
- `bootstrap()` calls `await Supabase.initialize(url: env.supabaseUrl, anonKey: env.supabaseAnonKey)` before `runApp`.
- `env/` is gitignored; commit `env/example.json`. Run commands per `11-environments.md` (`--dart-define-from-file`).
- `pubspec.yaml` re-adds `supabase_flutter` and `connectivity_plus` (and `dio` only if a function call needs it — not expected this slice).

---

## 5. Auth (anonymous-first, Google + Apple)

### 5.1 Identity states
- **Logged out (launch default):** device-user UUID, fully offline, sync off.
- **Logged in:** Supabase session; `auth.uid()` owns data; sync on.

### 5.2 Flow
`supabase.auth.signInWithOAuth(OAuthProvider.google | apple, redirectTo: 'pauz://login-callback')`. The native URL scheme (Section 7) + go_router complete the session on the deep-link callback. First session fires `handle_new_user` → `profiles` row.

### 5.3 State & routing
- `authProvider` = `StreamProvider<User?>` over `supabase.auth.onAuthStateChange`.
- **No redirect-gate**: Home is always reachable. Auth state drives sync on/off and Settings UI only.

### 5.4 UI
- **Auth screen** `/auth` (design screen 6): logo, tagline, "Continue with Apple", "Continue with Google", error state. Strings via ARB.
- **Settings screen** (Phase 1 placeholder → real this slice): logged out → "Sign in to sync" → `/auth`; logged in → display name/email, sync status, "Sign out". Optional subtle Home "Sign in to sync" prompt.

### 5.5 Sign-out (MVP)
Clears the Supabase session. Local Drift data is retained; app reverts to offline/device-user behavior for new writes. No local wipe.

---

## 6. Identity Re-stamp (first login)

On the first logged-out → logged-in transition per device, before the first push:
- `UPDATE snapshots SET userId = <auth.uid()>, updatedAt = now(), isSynced = false WHERE userId = <deviceUserId>`; enqueue an upsert per affected row.
- Guarded by a Hive flag (`restamp_done`) → one-shot, idempotent, never clobbers rows pulled from other devices.
- After re-stamp, `currentUserId` resolves to `auth.uid()` while a session exists; logged out reverts to device UUID.
- Reuses the `// Phase 2:` markers already in `device_user.dart` and `snapshot_repository.dart`.

---

## 7. iOS Native Flavors (full 3-scheme)

Per `11-environments.md`:
- **3 xcconfigs** (`Dev`/`QC`/`Prod`) over Flutter's Debug/Release: `PRODUCT_BUNDLE_IDENTIFIER` (`app.pauz.dev`/`.qc`/`app.pauz`), display name (Pauz Dev/QC/Pauz), env-file association.
- **3 schemes** (dev/qc/prod), each running its entry point with `--dart-define-from-file`.
- **`Info.plist`:** register the `pauz` URL scheme (handles `pauz://login-callback` and `pauz://snapshot/:id`).
- **Apple Sign In capability** on the target.

**Automation honesty:** xcconfigs, `Info.plist`, entry points → scripted directly. **Xcode scheme creation + capability toggles** are fragile to automate; the plan provides exact ordered **manual Xcode steps** marked as user actions, each with a verification command (`flutter build ios --flavor dev -t lib/main_dev.dart`). Scheme work is not claimed done until the user confirms.

---

## 8. Sync Engine

A `SyncEngine` service (provider-wired; started when `authProvider` has a session):
- **Push:** drain `SyncQueue`; upsert each op to Supabase; on success set `isSynced = true` + remove queue row; on failure leave queued for retry. (`06-feature-notes.md`.)
- **Pull:** on connectivity-return and app-resume, fetch remote snapshots `WHERE updated_at > <lastSyncAt>` (Hive watermark), upsert into Drift; advance watermark.
- **Conflict:** last-write-wins on `updated_at` (millis), both directions.
- **Triggers:** `connectivity_plus` listener (flush on reconnect) + app-lifecycle observer (pull on resume) + immediate flush after a local write when online.
- **Scope:** snapshots only (projects table exists; project CRUD UI is later).

---

## 9. Error Handling & Edge Cases

- **Offline writes:** local-first; queue accumulates, flushes on reconnect.
- **Push failure:** row stays queued, retried next trigger; UI never blocked.
- **Pull/merge conflict:** last-write-wins; older `updated_at` loses, no data-loss surface.
- **OAuth cancel/failure:** Auth screen shows a localized error, stays put; no partial session.
- **Token/session expiry:** `supabase_flutter` auto-refreshes; on hard auth loss `authProvider` emits null → sync stops, app continues offline.
- **Deep-link callback (cold/warm):** go_router handles `pauz://login-callback` in both states.
- **Re-stamp:** Hive-guarded one-shot; idempotent.
- **Logout mid-sync:** in-flight ops finish or stay queued; engine stops cleanly.

---

## 10. Testing Strategy

- **TDD on logic (local Supabase stack):** push (queue drain → rows upserted, `isSynced` flipped); pull-merge last-write-wins (older loses / newer wins, both directions); watermark advance; re-stamp correctness + idempotency. Run against `supabase start` with email/anonymous auth — verifiable here, no cloud provisioning.
- **Widget tests:** Auth screen (both buttons + error state); Settings (logged-in vs logged-out).
- **User-verified (cannot run here):** real Google/Apple OAuth round-trip (your provider credentials + device/simulator); iOS scheme builds in Xcode. Plan flags these with exact steps.
- **Gate:** `flutter test` green; `flutter analyze` clean.
- **Out of scope:** Realtime, AI summary, projects CRUD, golden/RTL.

---

## 11. Dependencies

Re-added this slice: `supabase_flutter`, `connectivity_plus` (and `dio` only if needed — not expected). Dev/test: local Supabase CLI stack (Docker). Everything else carries over from Phase 1.

---

## 12. What the User Provisions (cannot be automated here)

- Two hosted Supabase projects (shared dev/qc + prod); run `supabase db push`.
- Google OAuth client IDs (iOS + Android + Web) in Google Cloud; add to Supabase Auth.
- Apple Service ID + key in Apple Developer; enable Sign in with Apple; add to Supabase.
- Redirect URLs matching each bundle ID; fill `env/*.json` with real URL/anon keys.
- Xcode: create the 3 schemes + add Apple Sign In capability (plan provides steps).

---

## 13. Phase Boundary (what Phase 3+ picks up)

- Lock-screen widget reads synced snapshot data (`widget_bridge` + native WidgetKit/Glance).
- Reminders (`flutter_local_notifications`).
- Stats screen + `ai-summary` edge function (consumes synced data + `dio`).
- Projects CRUD UI (table + RLS already exist).
