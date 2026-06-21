# Phase 2 — Cloud, Auth & Sync Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Supabase backend, anonymous-first Google/Apple auth, device-user→account re-stamp, and multi-device snapshot sync (push + pull, last-write-wins) on top of the merged Phase 1 offline core loop, plus full 3-scheme iOS flavors.

**Architecture:** Drift stays the single reactive source of truth. A `SnapshotRemote` interface abstracts Supabase; a `SyncEngine` drains the Phase 1 `SyncQueue` (push) and pulls remote changes on connect/resume (last-write-wins on `updated_at`). Identity resolves at write-time to the Supabase session user when logged in, else the Phase 1 device-user UUID; on first login a Hive-guarded one-shot re-stamps local rows. No auth redirect-gate — the app remains usable offline.

**Tech Stack:** Flutter 3.44.2 (fvm), Dart ^3.12, Drift 2.34, flutter_riverpod 3.x (manual providers), go_router 17.x, hive 2.x, supabase_flutter, connectivity_plus, Supabase CLI + Docker (local stack), gen-l10n.

**Spec:** `docs/superpowers/specs/2026-06-20-phase2-cloud-auth-sync-design.md`

## Global Constraints

- **Flutter runner:** all `flutter`/`dart` commands run through `fvm` (e.g. `fvm flutter test`). Pinned `3.44.2`.
- **No hardcoded user-facing strings.** Every label/caption resolves through generated `AppLocalizations` (ARB). Languages: `en` (template) + `vi`; both ARB files keep IDENTICAL key sets. `AppLocalizations.of(context)` is non-nullable (`nullable-getter: false`).
- **Riverpod 3.x idioms only.** `Notifier`/`NotifierProvider`, `Provider`, `StreamProvider.autoDispose`. No `StateProvider`/`StateNotifierProvider`.
- **Theme tokens via `AppColors`** (`lib/app/theme.dart`) — no inline hex where an `AppColors` equivalent exists. `kCardRadius` 12, `kButtonRadius` 8.
- **`.when(error: (_, _) => ...)`** — single underscores (Dart `unnecessary_underscores`).
- **Anonymous-first, no redirect-gate.** Home is always reachable. Auth state only toggles sync + Settings UI.
- **Identity at write-time:** `currentUserId = supabase session user id ?? deviceUserId`. Logged out → device UUID, sync off. Logged in → `auth.uid()`, sync on.
- **Conflict resolution:** last-write-wins on `updated_at` (int millis), both directions.
- **Sync engine logic is unit-tested** via a `SnapshotRemote` fake + in-memory Drift (no live Supabase needed). `SupabaseSnapshotRemote`, migrations, real OAuth, and iOS scheme builds are verified against the local Supabase stack / Xcode / a device — these are **user-verified** steps, flagged per task.
- **Offline only for sync-touching imports in tests:** never construct the real `Supabase.instance` in a `flutter test`.
- **Bundle IDs:** `app.pauz.dev` / `app.pauz.qc` / `app.pauz` (prod). Android already has flavors from Phase 1 (`com.sonhoang.pauz` + `.dev`/`.qc` suffixes — keep as-is; do not rename).
- **Supabase deep link:** `pauz://login-callback`. Widget deep link `pauz://snapshot/:id` (registered now, exercised in Phase 3).
- **Commit after every task** with the message in that task's final step.

---

## File Structure

**Backend / infra**
- `supabase/config.toml` (create, via `supabase init`) — local stack config.
- `supabase/migrations/0001_phase2_schema.sql` (create) — profiles/projects/snapshots + RLS + triggers.
- `env/example.json` (create) — env-var template; `env/*.json` gitignored.
- `.gitignore` (modify) — ignore `/env/*.json`.
- `pubspec.yaml` (modify) — add `supabase_flutter`, `connectivity_plus`.
- `lib/app/env.dart` (modify) — add `supabaseUrl` + `supabaseAnonKey`.
- `lib/bootstrap.dart` (modify) — `Supabase.initialize`.

**Auth**
- `lib/data/remote/supabase_auth.dart` (create) — thin auth wrapper (signInWithGoogle/Apple, signOut, authStateChanges, currentUserId).
- `lib/features/auth/auth_screen.dart` (create) — Google/Apple buttons + error.
- `lib/features/settings/settings_screen.dart` (create) — sign in/out + sync status.
- `lib/app/router.dart` (modify) — add `/auth`; replace Settings placeholder.
- `lib/l10n/app_en.arb` + `app_vi.arb` (modify) — auth/settings strings.

**Identity / sync**
- `lib/data/local/database.dart` (modify) — sync query methods + restamp + remote-upsert.
- `lib/data/remote/snapshot_remote.dart` (create) — `SnapshotRemote` interface + `RemoteSnapshot` DTO.
- `lib/data/remote/supabase_snapshot_remote.dart` (create) — real impl.
- `lib/data/repositories/snapshot_repository.dart` (modify) — identity resolver.
- `lib/services/sync_engine.dart` (create) — push/pull/merge/watermark + triggers.
- `lib/services/restamp_service.dart` (create) — first-login one-shot.
- `lib/providers/providers.dart` (modify) — auth/remote/sync/identity providers.

**iOS native**
- `ios/Flutter/Dev.xcconfig` / `QC.xcconfig` / `Prod.xcconfig` (create).
- `ios/Runner/Info.plist` (modify) — `pauz` URL scheme.
- Xcode schemes + Apple Sign In capability (manual steps, Task 13).

**Tests** mirror under `test/`.

---

## Task 1: Dependencies, env files, Env Supabase fields

**Files:**
- Modify: `pubspec.yaml`
- Create: `env/example.json`
- Modify: `.gitignore`
- Modify: `lib/app/env.dart`
- Modify: `test/app/env_test.dart`

**Interfaces:**
- Consumes: Phase 1 `Env` (flavor/appName/bannerColor/showBanner).
- Produces: `Env.supabaseUrl` / `Env.supabaseAnonKey` (String, const from `--dart-define`); resolvable deps `supabase_flutter`, `connectivity_plus`.

- [ ] **Step 1: Add dependencies to `pubspec.yaml`**

Under `dependencies:` (after the `# Remote` concept — add a Remote group below `uuid`):

```yaml
  # Remote + sync
  supabase_flutter: ^2.8.0
  connectivity_plus: ^7.1.1
```

- [ ] **Step 2: Resolve**

Run: `fvm flutter pub get`
Expected: `Got dependencies!` — no version-solve errors. If `supabase_flutter` pins an incompatible transitive (e.g. `web`/`http`), report the exact conflict as BLOCKED rather than guessing.

- [ ] **Step 3: Create `env/example.json`**

```json
{
  "SUPABASE_URL_SHARED": "https://YOUR-SHARED-PROJECT.supabase.co",
  "SUPABASE_KEY_SHARED": "YOUR_SHARED_ANON_KEY",
  "SUPABASE_URL_PROD": "https://YOUR-PROD-PROJECT.supabase.co",
  "SUPABASE_KEY_PROD": "YOUR_PROD_ANON_KEY"
}
```

- [ ] **Step 4: Ignore real env files in `.gitignore`**

Append:

```gitignore
# Env secrets — never commit (example.json is the committed template)
/env/*.json
!/env/example.json
```

- [ ] **Step 5: Update the failing env test first**

Add to `test/app/env_test.dart` (keep existing tests):

```dart
  test('env exposes supabase fields (empty when no dart-define)', () {
    const env = Env.dev();
    expect(env.supabaseUrl, isA<String>());
    expect(env.supabaseAnonKey, isA<String>());
  });
```

- [ ] **Step 6: Run to verify it fails**

Run: `fvm flutter test test/app/env_test.dart`
Expected: FAIL — `supabaseUrl` getter not defined.

- [ ] **Step 7: Add Supabase fields to `lib/app/env.dart`**

Add two `final String` fields and set them in each const constructor (dev+qc share `SHARED`, prod uses `PROD`). Full file:

```dart
import 'package:flutter/material.dart';

enum Flavor { dev, qc, prod }

@immutable
class Env {
  // ignore: unused_element
  const Env._({
    required this.flavor,
    required this.appName,
    required this.bannerColor,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
  });

  const Env.dev()
      : flavor = Flavor.dev,
        appName = 'Pauz Dev',
        bannerColor = const Color(0xFFB7472A),
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED'),
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED');

  const Env.qc()
      : flavor = Flavor.qc,
        appName = 'Pauz QC',
        bannerColor = const Color(0xFF1D9E75),
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED'),
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED');

  const Env.prod()
      : flavor = Flavor.prod,
        appName = 'Pauz',
        bannerColor = const Color(0xFF534AB7),
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_PROD'),
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_PROD');

  final Flavor flavor;
  final String appName;
  final Color bannerColor;
  final String supabaseUrl;
  final String supabaseAnonKey;

  bool get showBanner => flavor != Flavor.prod;
}
```

- [ ] **Step 8: Run env test + analyze**

Run: `fvm flutter test test/app/env_test.dart && fvm flutter analyze`
Expected: env tests pass; no analyzer issues.

- [ ] **Step 9: Commit**

```bash
git add pubspec.yaml pubspec.lock env/example.json .gitignore lib/app/env.dart test/app/env_test.dart
git commit -m "chore: phase 2 deps + supabase env config"
```

---

## Task 2: Supabase local project + schema migration

**Files:**
- Create: `supabase/config.toml` (+ scaffolding) via `supabase init`
- Create: `supabase/migrations/0001_phase2_schema.sql`

**Interfaces:**
- Consumes: nothing (infra).
- Produces: Postgres schema (`profiles`, `projects`, `snapshots`) + RLS + triggers that the app + `SupabaseSnapshotRemote` rely on. Column names (snake_case): `user_id`, `project_id`, `next_step`, `created_at`, `updated_at`, `resumed_at`, `tags` (text[]), `links` (jsonb), `status`.

> **Verification note:** this task is infra. It is verified by applying the migration to the local stack (`supabase start` + `supabase db reset`), which needs Docker. The implementer must run that; there is no Dart test. If Docker/stack cannot start in the environment, report DONE_WITH_CONCERNS with the migration written + `supabase db lint` (or psql syntax check) output, and flag for user verification.

- [ ] **Step 1: Initialize Supabase (non-interactive)**

Run: `supabase init` (from repo root). If it prompts, accept defaults; do NOT generate VS Code settings.
Expected: creates `supabase/config.toml` and `supabase/` scaffolding.

- [ ] **Step 2: Write the schema migration**

Create `supabase/migrations/0001_phase2_schema.sql`:

```sql
-- Phase 2 schema: profiles, projects, snapshots + RLS + triggers

create table if not exists profiles (
  id               uuid primary key references auth.users(id) on delete cascade,
  display_name     text,
  is_pro           boolean default false,
  pro_expires_at   timestamptz,
  monthly_count    int default 0,
  reminder_enabled boolean default true,
  locale           text default 'en',
  created_at       timestamptz default now()
);

create table if not exists projects (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  name       text not null,
  color      text default '#534AB7',
  created_at timestamptz default now()
);

create table if not exists snapshots (
  id          uuid primary key,
  user_id     uuid not null references auth.users(id) on delete cascade,
  project_id  uuid references projects(id) on delete set null,
  task        text not null,
  progress    text,
  next_step   text,
  tags        text[] default '{}',
  links       jsonb default '[]',
  status      text default 'active',
  created_at  timestamptz default now(),
  updated_at  timestamptz default now(),
  resumed_at  timestamptz
);

create index if not exists idx_snapshots_user_updated
  on snapshots(user_id, updated_at desc);

-- RLS
alter table profiles  enable row level security;
alter table projects  enable row level security;
alter table snapshots enable row level security;

create policy "own profile" on profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);
create policy "own projects" on projects
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "own snapshots" on snapshots
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Auto-create profile on signup
create or replace function handle_new_user()
returns trigger as $$
begin
  insert into profiles (id, display_name, locale)
  values (new.id, new.raw_user_meta_data->>'full_name', 'en');
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();

-- Bump updated_at on snapshot update
create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists snapshots_updated_at on snapshots;
create trigger snapshots_updated_at
  before update on snapshots
  for each row execute function update_updated_at();
```

> Note: `snapshots.id` has NO default — the client always supplies the Drift UUID (so local and remote ids match for upsert). The `updated_at` trigger bumps server-side on UPDATE; the sync engine still sends client `updated_at` for last-write-wins comparison and uses upsert (insert-or-update) so the client value is authoritative on insert.

- [ ] **Step 3: Apply migration to the local stack**

Run: `supabase start` (first run pulls Docker images — may take minutes), then `supabase db reset`
Expected: `Applying migration 0001_phase2_schema.sql...` then a healthy local stack. Capture the local `API URL` and `anon key` from `supabase status` (used later for local verification of Task 11).

> If Docker is unavailable: run `supabase db lint` if possible, otherwise report the migration as written and mark stack-apply as user-verified.

- [ ] **Step 4: Commit**

```bash
git add supabase/
git commit -m "feat: supabase schema migration (profiles/projects/snapshots + RLS)"
```

---

## Task 3: Supabase init in bootstrap + client provider

**Files:**
- Modify: `lib/bootstrap.dart`
- Modify: `lib/providers/providers.dart`

**Interfaces:**
- Consumes: `Env.supabaseUrl`/`supabaseAnonKey` (Task 1).
- Produces: `supabaseClientProvider` → `SupabaseClient` (throws-until-overridden in tests). `Supabase.initialize(...)` called in `bootstrap` before `runApp`.

- [ ] **Step 1: Add `Supabase.initialize` to `bootstrap`**

In `lib/bootstrap.dart`, add the import `import 'package:supabase_flutter/supabase_flutter.dart';` and initialize after Hive, before `runApp`:

```dart
Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final settingsBox = await Hive.openBox<String>('settings');
  await Supabase.initialize(
    url: env.supabaseUrl,
    anonKey: env.supabaseAnonKey,
    authOptions: const FlutterAuthClientOptions(authFlowType: AuthFlowType.pkce),
  );
  runApp(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(env),
        settingsBoxProvider.overrideWithValue(settingsBox),
        supabaseClientProvider.overrideWithValue(Supabase.instance.client),
      ],
      child: const PauzApp(),
    ),
  );
}
```

- [ ] **Step 2: Add `supabaseClientProvider` to `lib/providers/providers.dart`**

Add the import `import 'package:supabase_flutter/supabase_flutter.dart';` and:

```dart
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => throw UnimplementedError('override in bootstrap'),
);
```

- [ ] **Step 3: Analyze + full test suite**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no analyzer issues; all existing tests pass (bootstrap isn't exercised by tests; the throws-until-overridden provider is only built when overridden).

- [ ] **Step 4: Commit**

```bash
git add lib/bootstrap.dart lib/providers/providers.dart
git commit -m "feat: initialize supabase in bootstrap + client provider"
```

---

## Task 4: Auth wrapper + auth providers + identity resolver

**Files:**
- Create: `lib/data/remote/supabase_auth.dart`
- Modify: `lib/providers/providers.dart`
- Create: `test/data/identity_resolver_test.dart`

**Interfaces:**
- Consumes: `supabaseClientProvider` (Task 3), `deviceUserProvider` (Phase 1).
- Produces:
  - `class SupabaseAuth { SupabaseAuth(this._client); Stream<AuthState> authStateChanges(); String? get currentUserId; Future<void> signInWithGoogle(); Future<void> signInWithApple(); Future<void> signOut(); }`
  - `supabaseAuthProvider` → `SupabaseAuth`.
  - `authStateProvider` → `StreamProvider<User?>`.
  - `Future<String> resolveCurrentUserId({required String? authUserId, required DeviceUser deviceUser})` (pure helper) and `currentUserIdResolverProvider` → `Future<String> Function()`.

- [ ] **Step 1: Write the failing identity-resolver test**

`test/data/identity_resolver_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/device_user.dart';
import 'package:pauz/data/remote/supabase_auth.dart';

void main() {
  setUp(() => Hive.init('./.dart_tool/hive_identity_test'));
  tearDown(() async => Hive.deleteFromDisk());

  test('returns auth id when logged in', () async {
    final box = await Hive.openBox<String>('settings_id');
    final id = await resolveCurrentUserId(
      authUserId: 'auth-123', deviceUser: DeviceUser(box));
    expect(id, 'auth-123');
  });

  test('falls back to device id when logged out', () async {
    final box = await Hive.openBox<String>('settings_id2');
    final device = DeviceUser(box);
    final expected = await device.getOrCreateId();
    final id = await resolveCurrentUserId(authUserId: null, deviceUser: device);
    expect(id, expected);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/data/identity_resolver_test.dart`
Expected: FAIL — `supabase_auth.dart` / `resolveCurrentUserId` not found.

- [ ] **Step 3: Create `lib/data/remote/supabase_auth.dart`**

```dart
import 'package:supabase_flutter/supabase_flutter.dart';

import '../local/device_user.dart';

const _kRedirect = 'pauz://login-callback';

class SupabaseAuth {
  SupabaseAuth(this._client);
  final SupabaseClient _client;

  Stream<AuthState> authStateChanges() => _client.auth.onAuthStateChange;
  String? get currentUserId => _client.auth.currentUser?.id;

  Future<void> signInWithGoogle() =>
      _client.auth.signInWithOAuth(OAuthProvider.google, redirectTo: _kRedirect);

  Future<void> signInWithApple() =>
      _client.auth.signInWithOAuth(OAuthProvider.apple, redirectTo: _kRedirect);

  Future<void> signOut() => _client.auth.signOut();
}

/// Pure identity resolution: auth user id when present, else the device UUID.
Future<String> resolveCurrentUserId({
  required String? authUserId,
  required DeviceUser deviceUser,
}) async {
  if (authUserId != null && authUserId.isNotEmpty) return authUserId;
  return deviceUser.getOrCreateId();
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/data/identity_resolver_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Add auth + identity providers to `lib/providers/providers.dart`**

Add the import for `supabase_auth.dart` and:

```dart
final supabaseAuthProvider = Provider<SupabaseAuth>(
  (ref) => SupabaseAuth(ref.watch(supabaseClientProvider)),
);

final authStateProvider = StreamProvider<User?>((ref) {
  final auth = ref.watch(supabaseAuthProvider);
  return auth.authStateChanges().map((s) => s.session?.user);
});

/// Resolver used by the repository to stamp writes with the active identity.
final currentUserIdResolverProvider = Provider<Future<String> Function()>((ref) {
  final auth = ref.watch(supabaseAuthProvider);
  final deviceUser = ref.watch(deviceUserProvider);
  return () => resolveCurrentUserId(
        authUserId: auth.currentUserId,
        deviceUser: deviceUser,
      );
});
```

Add imports as needed (`package:supabase_flutter/supabase_flutter.dart` for `User`).

- [ ] **Step 6: Analyze + test**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no issues; all tests pass.

- [ ] **Step 7: Commit**

```bash
git add lib/data/remote/supabase_auth.dart lib/providers/providers.dart test/data/identity_resolver_test.dart
git commit -m "feat: supabase auth wrapper + identity resolver"
```

---

## Task 5: Repository uses the identity resolver

**Files:**
- Modify: `lib/data/repositories/snapshot_repository.dart`
- Modify: `lib/providers/providers.dart`
- Modify: `test/data/snapshot_repository_test.dart`

**Interfaces:**
- Consumes: `currentUserIdResolverProvider` (Task 4).
- Produces: `SnapshotRepository(AppDatabase db, {required Future<String> Function() resolveUserId, int Function()? now})`. `create` stamps `await resolveUserId()` instead of always the device id. `markResumed` unchanged.

- [ ] **Step 1: Update the repository test first**

In `test/data/snapshot_repository_test.dart`, change construction to the new signature. Replace the `setUp` repo line and add a logged-in case:

```dart
  setUp(() async {
    Hive.init('./.dart_tool/hive_repo_test');
    final box = await Hive.openBox<String>('settings_repo');
    db = AppDatabase(NativeDatabase.memory());
    final device = DeviceUser(box);
    repo = SnapshotRepository(db, resolveUserId: device.getOrCreateId, now: () => 5000);
  });
```

Add a test asserting an explicit resolver wins:

```dart
  test('create stamps the resolved (auth) user id', () async {
    final r = SnapshotRepository(db, resolveUserId: () async => 'auth-x', now: () => 7000);
    final id = await r.create(task: 'T');
    final row = await db.getSnapshotById(id);
    expect(row!.userId, 'auth-x');
  });
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/data/snapshot_repository_test.dart`
Expected: FAIL — named param `resolveUserId` not defined (old positional `_deviceUser`).

- [ ] **Step 3: Update `lib/data/repositories/snapshot_repository.dart`**

Replace the constructor + `create`'s identity line (keep everything else identical, including `syncTableName:` and the Phase 2 comment):

```dart
class SnapshotRepository {
  SnapshotRepository(
    this._db, {
    required Future<String> Function() resolveUserId,
    int Function()? now,
  })  : _resolveUserId = resolveUserId,
        _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final Future<String> Function() _resolveUserId;
  final int Function() _now;
  static const _uuid = Uuid();

  Future<String> create({
    required String task,
    String? progress,
    String? nextStep,
    List<String> tags = const [],
    List<SnapshotLink> links = const [],
  }) async {
    final id = _uuid.v4();
    final userId = await _resolveUserId();
    final ts = _now();
    // ... rest identical to Phase 1 (insertSnapshot + enqueue insert) ...
```

Keep the `insertSnapshot`, `enqueue(... syncTableName: 'snapshots' ...)`, `markResumed`, and `watch*` bodies exactly as they are. Remove the `device_user.dart` import (no longer referenced).

- [ ] **Step 4: Update `snapshotRepositoryProvider` in `lib/providers/providers.dart`**

```dart
final snapshotRepositoryProvider = Provider<SnapshotRepository>((ref) {
  return SnapshotRepository(
    ref.watch(databaseProvider),
    resolveUserId: ref.watch(currentUserIdResolverProvider),
  );
});
```

Remove the now-unused `deviceUserProvider` import line only if nothing else uses it (it's still used by `currentUserIdResolverProvider`, so keep it).

- [ ] **Step 5: Run repository tests + full suite + analyze**

Run: `fvm flutter test test/data/snapshot_repository_test.dart && fvm flutter analyze && fvm flutter test`
Expected: repository tests pass (incl. the new auth-id case); no analyzer issues; full suite green.

- [ ] **Step 6: Commit**

```bash
git add lib/data/repositories/snapshot_repository.dart lib/providers/providers.dart test/data/snapshot_repository_test.dart
git commit -m "feat: repository stamps writes with resolved identity"
```

---

## Task 6: Drift sync + restamp + remote-upsert methods

**Files:**
- Modify: `lib/data/local/database.dart`
- Modify: `test/data/database_test.dart`

**Interfaces:**
- Consumes: Phase 1 `AppDatabase` / `Snapshot` / companions.
- Produces on `AppDatabase`:
  - `Future<List<SyncQueueData>> getPendingSyncOps()` (ordered by id asc)
  - `Future<void> deleteSyncOp(int id)`
  - `Future<void> markSnapshotSynced(String id)`
  - `Future<void> upsertSnapshotFromRemote(SnapshotsCompanion c)` (insert-or-replace by PK)
  - `Future<int> restampUserId(String oldId, String newId, int now)` → count updated; sets `userId=newId, updatedAt=now, isSynced=false` where `userId=oldId`.

- [ ] **Step 1: Write failing tests**

Append to `test/data/database_test.dart`:

```dart
  test('getPendingSyncOps returns queued ops; deleteSyncOp removes one', () async {
    await db.enqueue(SyncQueueCompanion.insert(
      operation: 'insert', syncTableName: 'snapshots', rowId: 'a', payload: '{}', createdAt: 1));
    final ops = await db.getPendingSyncOps();
    expect(ops, hasLength(1));
    await db.deleteSyncOp(ops.first.id);
    expect(await db.getPendingSyncOps(), isEmpty);
  });

  test('markSnapshotSynced flips isSynced', () async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 's', userId: 'u', task: 't', createdAt: 1, updatedAt: 1));
    await db.markSnapshotSynced('s');
    expect((await db.getSnapshotById('s'))!.isSynced, isTrue);
  });

  test('upsertSnapshotFromRemote inserts then replaces by id', () async {
    await db.upsertSnapshotFromRemote(SnapshotsCompanion.insert(
      id: 'r', userId: 'u', task: 'first', createdAt: 1, updatedAt: 1,
      isSynced: const Value(true)));
    await db.upsertSnapshotFromRemote(SnapshotsCompanion.insert(
      id: 'r', userId: 'u', task: 'second', createdAt: 1, updatedAt: 2,
      isSynced: const Value(true)));
    final row = await db.getSnapshotById('r');
    expect(row!.task, 'second');
  });

  test('restampUserId rewrites device rows to auth id', () async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 'x', userId: 'device-1', task: 't', createdAt: 1, updatedAt: 1,
      isSynced: const Value(true)));
    final n = await db.restampUserId('device-1', 'auth-1', 9000);
    expect(n, 1);
    final row = await db.getSnapshotById('x');
    expect(row!.userId, 'auth-1');
    expect(row.updatedAt, 9000);
    expect(row.isSynced, isFalse);
  });
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/data/database_test.dart`
Expected: FAIL — methods not defined.

- [ ] **Step 3: Add methods to `AppDatabase` in `lib/data/local/database.dart`**

Inside the `AppDatabase` class (after `enqueue`):

```dart
  Future<List<SyncQueueData>> getPendingSyncOps() {
    return (select(syncQueue)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  Future<void> deleteSyncOp(int id) =>
      (delete(syncQueue)..where((t) => t.id.equals(id))).go();

  Future<void> markSnapshotSynced(String id) {
    return (update(snapshots)..where((t) => t.id.equals(id)))
        .write(const SnapshotsCompanion(isSynced: Value(true)));
  }

  Future<void> upsertSnapshotFromRemote(SnapshotsCompanion c) =>
      into(snapshots).insertOnConflictUpdate(c);

  Future<int> restampUserId(String oldId, String newId, int now) {
    return (update(snapshots)..where((t) => t.userId.equals(oldId))).write(
      SnapshotsCompanion(
        userId: Value(newId),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/data/database_test.dart`
Expected: PASS (Phase 1 tests + 4 new).

- [ ] **Step 5: Commit**

```bash
git add lib/data/local/database.dart test/data/database_test.dart
git commit -m "feat: drift sync/restamp/upsert query methods"
```

---

## Task 7: SnapshotRemote interface + fake + last-write-wins merge

**Files:**
- Create: `lib/data/remote/snapshot_remote.dart`
- Create: `test/services/merge_test.dart`

**Interfaces:**
- Consumes: nothing (pure).
- Produces:
  - `class RemoteSnapshot { final String id, userId, task; final String? progress, nextStep, projectId; final List<String> tags; final String linksJson; final String status; final int createdAt, updatedAt; final int? resumedAt; const RemoteSnapshot({...}); }`
  - `abstract class SnapshotRemote { Future<void> upsert(RemoteSnapshot s); Future<void> deleteById(String id); Future<List<RemoteSnapshot>> fetchUpdatedSince(int sinceMillis, String userId); }`
  - `class FakeSnapshotRemote implements SnapshotRemote { ... }` (in-memory; records upserts; `fetchUpdatedSince` filters by `updatedAt > since`).
  - `bool remoteWins(int remoteUpdatedAt, int localUpdatedAt)` → `remoteUpdatedAt > localUpdatedAt`.

- [ ] **Step 1: Write the failing merge test**

`test/services/merge_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';

void main() {
  test('remoteWins only when strictly newer', () {
    expect(remoteWins(2, 1), isTrue);
    expect(remoteWins(1, 1), isFalse);
    expect(remoteWins(1, 2), isFalse);
  });

  test('fake remote fetchUpdatedSince filters by updatedAt', () async {
    final remote = FakeSnapshotRemote();
    await remote.upsert(const RemoteSnapshot(
      id: 'a', userId: 'u', task: 't', tags: [], linksJson: '[]',
      status: 'active', createdAt: 1, updatedAt: 5));
    await remote.upsert(const RemoteSnapshot(
      id: 'b', userId: 'u', task: 't', tags: [], linksJson: '[]',
      status: 'active', createdAt: 1, updatedAt: 1));
    final since = await remote.fetchUpdatedSince(3, 'u');
    expect(since.map((r) => r.id), ['a']);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/services/merge_test.dart`
Expected: FAIL — `snapshot_remote.dart` not found.

- [ ] **Step 3: Create `lib/data/remote/snapshot_remote.dart`**

```dart
class RemoteSnapshot {
  const RemoteSnapshot({
    required this.id,
    required this.userId,
    required this.task,
    this.progress,
    this.nextStep,
    this.projectId,
    this.tags = const [],
    this.linksJson = '[]',
    this.status = 'active',
    required this.createdAt,
    required this.updatedAt,
    this.resumedAt,
  });

  final String id;
  final String userId;
  final String task;
  final String? progress;
  final String? nextStep;
  final String? projectId;
  final List<String> tags;
  final String linksJson;
  final String status;
  final int createdAt;
  final int updatedAt;
  final int? resumedAt;
}

abstract class SnapshotRemote {
  Future<void> upsert(RemoteSnapshot s);
  Future<void> deleteById(String id);
  Future<List<RemoteSnapshot>> fetchUpdatedSince(int sinceMillis, String userId);
}

/// Last-write-wins: remote replaces local only when strictly newer.
bool remoteWins(int remoteUpdatedAt, int localUpdatedAt) =>
    remoteUpdatedAt > localUpdatedAt;

class FakeSnapshotRemote implements SnapshotRemote {
  final Map<String, RemoteSnapshot> store = {};
  final List<RemoteSnapshot> upserts = [];
  bool throwOnUpsert = false;

  @override
  Future<void> upsert(RemoteSnapshot s) async {
    if (throwOnUpsert) throw Exception('network');
    store[s.id] = s;
    upserts.add(s);
  }

  @override
  Future<void> deleteById(String id) async {
    store.remove(id);
  }

  @override
  Future<List<RemoteSnapshot>> fetchUpdatedSince(int sinceMillis, String userId) async {
    return store.values
        .where((s) => s.userId == userId && s.updatedAt > sinceMillis)
        .toList();
  }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/services/merge_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/data/remote/snapshot_remote.dart test/services/merge_test.dart
git commit -m "feat: SnapshotRemote interface + fake + last-write-wins"
```

---

## Task 8: SyncEngine push (drain queue)

**Files:**
- Create: `lib/services/sync_engine.dart`
- Create: `test/services/sync_engine_push_test.dart`

**Interfaces:**
- Consumes: `AppDatabase` (Task 6), `SnapshotRemote`/`RemoteSnapshot` (Task 7), `decodeTags` (Phase 1 converters).
- Produces: `class SyncEngine { SyncEngine({required AppDatabase db, required SnapshotRemote remote, required Box<String> settingsBox, int Function()? now}); Future<void> pushPending(); }`. `pushPending` reads pending ops, maps each snapshot row → `RemoteSnapshot`, calls `remote.upsert` (or `deleteById` for delete ops), and on success `markSnapshotSynced` + `deleteSyncOp`. On a remote throw, leaves the op queued and stops (retry later).

- [ ] **Step 1: Write the failing push test**

`test/services/sync_engine_push_test.dart`:

```dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';
import 'package:pauz/services/sync_engine.dart';

void main() {
  late AppDatabase db;
  late FakeSnapshotRemote remote;
  late SyncEngine engine;
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_push_test');
    box = await Hive.openBox<String>('sync_push');
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeSnapshotRemote();
    engine = SyncEngine(db: db, remote: remote, settingsBox: box, now: () => 100);
  });
  tearDown(() async {
    await db.close();
    await Hive.deleteFromDisk();
  });

  Future<void> seedInsert(String id) async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: id, userId: 'u', task: 'T', createdAt: 1, updatedAt: 1));
    await db.enqueue(SyncQueueCompanion.insert(
      operation: 'insert', syncTableName: 'snapshots', rowId: id,
      payload: '{}', createdAt: 1));
  }

  test('pushPending upserts queued snapshots and clears the queue', () async {
    await seedInsert('a');
    await engine.pushPending();
    expect(remote.upserts.single.id, 'a');
    expect(await db.getPendingSyncOps(), isEmpty);
    expect((await db.getSnapshotById('a'))!.isSynced, isTrue);
  });

  test('pushPending leaves op queued on remote failure', () async {
    await seedInsert('b');
    remote.throwOnUpsert = true;
    await engine.pushPending();
    expect(await db.getPendingSyncOps(), hasLength(1));
    expect((await db.getSnapshotById('b'))!.isSynced, isFalse);
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/services/sync_engine_push_test.dart`
Expected: FAIL — `sync_engine.dart` not found.

- [ ] **Step 3: Create `lib/services/sync_engine.dart`**

```dart
import 'package:hive/hive.dart';

import '../data/local/converters.dart';
import '../data/local/database.dart';
import '../data/remote/snapshot_remote.dart';

class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required SnapshotRemote remote,
    required Box<String> settingsBox,
    int Function()? now,
  })  : _db = db,
        _remote = remote,
        _box = settingsBox,
        _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final SnapshotRemote _remote;
  final Box<String> _box;
  final int Function() _now;

  static const _watermarkKey = 'sync_watermark';

  RemoteSnapshot _toRemote(Snapshot s) => RemoteSnapshot(
        id: s.id,
        userId: s.userId,
        task: s.task,
        progress: s.progress,
        nextStep: s.nextStep,
        projectId: s.projectId,
        tags: decodeTags(s.tags),
        linksJson: s.links,
        status: s.status,
        createdAt: s.createdAt,
        updatedAt: s.updatedAt,
        resumedAt: s.resumedAt,
      );

  /// Drains the sync queue oldest-first. Stops on the first failure so order
  /// is preserved and the failed op is retried on the next trigger.
  Future<void> pushPending() async {
    final ops = await _db.getPendingSyncOps();
    for (final op in ops) {
      try {
        if (op.operation == 'delete') {
          await _remote.deleteById(op.rowId);
        } else {
          final row = await _db.getSnapshotById(op.rowId);
          if (row != null) await _remote.upsert(_toRemote(row));
        }
        if (op.operation != 'delete') await _db.markSnapshotSynced(op.rowId);
        await _db.deleteSyncOp(op.id);
      } catch (_) {
        return; // keep this and subsequent ops queued; retry later
      }
    }
  }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/services/sync_engine_push_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/services/sync_engine.dart test/services/sync_engine_push_test.dart
git commit -m "feat: sync engine push (drain queue)"
```

---

## Task 9: SyncEngine pull + last-write-wins merge + watermark

**Files:**
- Modify: `lib/services/sync_engine.dart`
- Create: `test/services/sync_engine_pull_test.dart`

**Interfaces:**
- Consumes: Task 8 `SyncEngine`, `remoteWins` (Task 7), `AppDatabase.upsertSnapshotFromRemote` (Task 6).
- Produces: `Future<void> pullSince(String userId)` — fetches `fetchUpdatedSince(watermark, userId)`, for each remote row applies it to Drift only when `remoteWins(remote.updatedAt, local?.updatedAt ?? -1)`, marks pulled rows `isSynced=true`, advances the Hive watermark to the max `updatedAt` seen. `int get watermark` / setter via Hive.

- [ ] **Step 1: Write the failing pull test**

`test/services/sync_engine_pull_test.dart`:

```dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';
import 'package:pauz/services/sync_engine.dart';

void main() {
  late AppDatabase db;
  late FakeSnapshotRemote remote;
  late SyncEngine engine;
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_pull_test');
    box = await Hive.openBox<String>('sync_pull');
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeSnapshotRemote();
    engine = SyncEngine(db: db, remote: remote, settingsBox: box, now: () => 100);
  });
  tearDown(() async {
    await db.close();
    await Hive.deleteFromDisk();
  });

  test('pull inserts new remote rows and advances watermark', () async {
    await remote.upsert(const RemoteSnapshot(
      id: 'r1', userId: 'u', task: 'remote', tags: [], linksJson: '[]',
      status: 'active', createdAt: 1, updatedAt: 50));
    await engine.pullSince('u');
    expect((await db.getSnapshotById('r1'))!.task, 'remote');
    expect(engine.watermark, 50);
  });

  test('pull respects last-write-wins (older remote ignored)', () async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 'r2', userId: 'u', task: 'local-new', createdAt: 1, updatedAt: 80));
    await remote.upsert(const RemoteSnapshot(
      id: 'r2', userId: 'u', task: 'remote-old', tags: [], linksJson: '[]',
      status: 'active', createdAt: 1, updatedAt: 30));
    await engine.pullSince('u');
    expect((await db.getSnapshotById('r2'))!.task, 'local-new');
  });

  test('pull applies newer remote over older local', () async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 'r3', userId: 'u', task: 'local-old', createdAt: 1, updatedAt: 10));
    await remote.upsert(const RemoteSnapshot(
      id: 'r3', userId: 'u', task: 'remote-new', tags: [], linksJson: '[]',
      status: 'active', createdAt: 1, updatedAt: 90));
    await engine.pullSince('u');
    expect((await db.getSnapshotById('r3'))!.task, 'remote-new');
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/services/sync_engine_pull_test.dart`
Expected: FAIL — `pullSince` / `watermark` not defined.

- [ ] **Step 3: Add pull + watermark to `lib/services/sync_engine.dart`**

Add the `drift` import for `Value` (`import 'package:drift/drift.dart' show Value;`) at the top, and these members to `SyncEngine`:

```dart
  int get watermark => int.tryParse(_box.get(_watermarkKey) ?? '0') ?? 0;
  set watermark(int v) => _box.put(_watermarkKey, v.toString());

  SnapshotsCompanion _fromRemote(RemoteSnapshot r) => SnapshotsCompanion.insert(
        id: r.id,
        userId: r.userId,
        task: r.task,
        progress: Value(r.progress),
        nextStep: Value(r.nextStep),
        projectId: Value(r.projectId),
        tags: Value(encodeTags(r.tags)),
        links: Value(r.linksJson),
        status: Value(r.status),
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        resumedAt: Value(r.resumedAt),
        isSynced: const Value(true),
      );

  Future<void> pullSince(String userId) async {
    final remotes = await _remote.fetchUpdatedSince(watermark, userId);
    var maxSeen = watermark;
    for (final r in remotes) {
      final local = await _db.getSnapshotById(r.id);
      if (remoteWins(r.updatedAt, local?.updatedAt ?? -1)) {
        await _db.upsertSnapshotFromRemote(_fromRemote(r));
      }
      if (r.updatedAt > maxSeen) maxSeen = r.updatedAt;
    }
    watermark = maxSeen;
  }
```

Add the `encodeTags` import (`import '../data/local/converters.dart';` is already present from Task 8).

- [ ] **Step 4: Run to verify it passes**

Run: `fvm flutter test test/services/sync_engine_pull_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/services/sync_engine.dart test/services/sync_engine_pull_test.dart
git commit -m "feat: sync engine pull + last-write-wins + watermark"
```

---

## Task 10: Re-stamp service (first-login one-shot)

**Files:**
- Create: `lib/services/restamp_service.dart`
- Create: `test/services/restamp_service_test.dart`

**Interfaces:**
- Consumes: `AppDatabase.restampUserId` (Task 6), `DeviceUser` (Phase 1), `Box<String>`.
- Produces: `class RestampService { RestampService({required AppDatabase db, required DeviceUser deviceUser, required Box<String> settingsBox, int Function()? now}); Future<int> restampIfNeeded(String authUserId); }` — guarded by Hive flag `restamp_done`; on first call rewrites device-owned rows to `authUserId` and enqueues an update op per affected row so they push; returns count. Subsequent calls return 0 (idempotent).

- [ ] **Step 1: Write the failing test**

`test/services/restamp_service_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/local/device_user.dart';
import 'package:pauz/services/restamp_service.dart';

void main() {
  late AppDatabase db;
  late Box<String> box;
  late DeviceUser device;

  setUp(() async {
    Hive.init('./.dart_tool/hive_restamp_test');
    box = await Hive.openBox<String>('restamp');
    db = AppDatabase(NativeDatabase.memory());
    device = DeviceUser(box);
  });
  tearDown(() async {
    await db.close();
    await Hive.deleteFromDisk();
  });

  test('restamps device rows to auth id once, enqueues pushes, idempotent', () async {
    final deviceId = await device.getOrCreateId();
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 's', userId: deviceId, task: 't', createdAt: 1, updatedAt: 1,
      isSynced: const Value(true)));
    final svc = RestampService(db: db, deviceUser: device, settingsBox: box, now: () => 9000);

    final n1 = await svc.restampIfNeeded('auth-1');
    expect(n1, 1);
    expect((await db.getSnapshotById('s'))!.userId, 'auth-1');
    expect(await db.getPendingSyncOps(), hasLength(1)); // queued for push

    final n2 = await svc.restampIfNeeded('auth-1');
    expect(n2, 0); // idempotent
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `fvm flutter test test/services/restamp_service_test.dart`
Expected: FAIL — `restamp_service.dart` not found.

- [ ] **Step 3: Create `lib/services/restamp_service.dart`**

```dart
import 'package:hive/hive.dart';

import '../data/local/database.dart';
import '../data/local/device_user.dart';

class RestampService {
  RestampService({
    required AppDatabase db,
    required DeviceUser deviceUser,
    required Box<String> settingsBox,
    int Function()? now,
  })  : _db = db,
        _deviceUser = deviceUser,
        _box = settingsBox,
        _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final DeviceUser _deviceUser;
  final Box<String> _box;
  final int Function() _now;

  static const _doneKey = 'restamp_done';

  /// One-shot: rewrite device-owned snapshots to [authUserId] and queue them
  /// for push. Guarded by a Hive flag so it never double-runs.
  Future<int> restampIfNeeded(String authUserId) async {
    if (_box.get(_doneKey) == 'true') return 0;
    final deviceId = await _deviceUser.getOrCreateId();
    final ts = _now();
    final affected = await _db.getPendingRestampRows(deviceId);
    final count = await _db.restampUserId(deviceId, authUserId, ts);
    for (final id in affected) {
      await _db.enqueue(SyncQueueCompanion.insert(
        operation: 'update',
        syncTableName: 'snapshots',
        rowId: id,
        payload: '{}',
        createdAt: ts,
      ));
    }
    await _box.put(_doneKey, 'true');
    return count;
  }
}
```

- [ ] **Step 4: Add the helper `getPendingRestampRows` to `AppDatabase`**

In `lib/data/local/database.dart`, add:

```dart
  Future<List<String>> getPendingRestampRows(String oldUserId) async {
    final rows = await (select(snapshots)..where((t) => t.userId.equals(oldUserId))).get();
    return rows.map((r) => r.id).toList();
  }
```

- [ ] **Step 5: Run to verify it passes**

Run: `fvm flutter test test/services/restamp_service_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/services/restamp_service.dart lib/data/local/database.dart test/services/restamp_service_test.dart
git commit -m "feat: first-login device->account re-stamp service"
```

---

## Task 11: SupabaseSnapshotRemote (real impl)

**Files:**
- Create: `lib/data/remote/supabase_snapshot_remote.dart`

**Interfaces:**
- Consumes: `SnapshotRemote`/`RemoteSnapshot` (Task 7), `SupabaseClient`.
- Produces: `class SupabaseSnapshotRemote implements SnapshotRemote { SupabaseSnapshotRemote(this._client); }` mapping `RemoteSnapshot` ↔ the `snapshots` table (millis ↔ timestamptz via `DateTime.fromMillisecondsSinceEpoch(...).toIso8601String()`; `tags` text[]; `links` jsonb from the stored JSON string).

> **Verification note:** This task touches the network. It is **not** unit-tested with a live Supabase here. Verify by: (a) `fvm flutter analyze` clean; (b) **user/local-stack verification** — with `supabase start` running and a signed-in (email/anon) session, a manual round-trip (upsert then `fetchUpdatedSince`) returns the row. The plan's automated gate for this task is analyze-clean + the mapping reviewed against Task 2's column names. Flag the round-trip as user-verified.

- [ ] **Step 1: Create `lib/data/remote/supabase_snapshot_remote.dart`**

```dart
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'snapshot_remote.dart';

class SupabaseSnapshotRemote implements SnapshotRemote {
  SupabaseSnapshotRemote(this._client);
  final SupabaseClient _client;

  static const _table = 'snapshots';

  String _iso(int millis) =>
      DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toIso8601String();
  int _millis(String iso) => DateTime.parse(iso).millisecondsSinceEpoch;

  Map<String, dynamic> _toRow(RemoteSnapshot s) => {
        'id': s.id,
        'user_id': s.userId,
        'project_id': s.projectId,
        'task': s.task,
        'progress': s.progress,
        'next_step': s.nextStep,
        'tags': s.tags,
        'links': jsonDecode(s.linksJson),
        'status': s.status,
        'created_at': _iso(s.createdAt),
        'updated_at': _iso(s.updatedAt),
        'resumed_at': s.resumedAt == null ? null : _iso(s.resumedAt!),
      };

  RemoteSnapshot _fromRow(Map<String, dynamic> r) => RemoteSnapshot(
        id: r['id'] as String,
        userId: r['user_id'] as String,
        projectId: r['project_id'] as String?,
        task: r['task'] as String,
        progress: r['progress'] as String?,
        nextStep: r['next_step'] as String?,
        tags: (r['tags'] as List?)?.cast<String>() ?? const [],
        linksJson: jsonEncode(r['links'] ?? []),
        status: (r['status'] as String?) ?? 'active',
        createdAt: _millis(r['created_at'] as String),
        updatedAt: _millis(r['updated_at'] as String),
        resumedAt: r['resumed_at] == null ? null : _millis(r['resumed_at'] as String),
      );

  @override
  Future<void> upsert(RemoteSnapshot s) =>
      _client.from(_table).upsert(_toRow(s));

  @override
  Future<void> deleteById(String id) =>
      _client.from(_table).delete().eq('id', id);

  @override
  Future<List<RemoteSnapshot>> fetchUpdatedSince(int sinceMillis, String userId) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .gt('updated_at', _iso(sinceMillis));
    return (rows as List).map((r) => _fromRow(r as Map<String, dynamic>)).toList();
  }
}
```

> **Implementer:** fix the obvious typo `r['resumed_at]` → `r['resumed_at']` while transcribing (left here so you verify the mapping rather than blind-paste). Confirm every key matches Task 2's snake_case columns.

- [ ] **Step 2: Analyze**

Run: `fvm flutter analyze`
Expected: no issues (after fixing the typo).

- [ ] **Step 3: Commit**

```bash
git add lib/data/remote/supabase_snapshot_remote.dart
git commit -m "feat: supabase snapshot remote (real impl)"
```

---

## Task 12: Sync wiring — providers, triggers, start/stop on auth

**Files:**
- Modify: `lib/providers/providers.dart`
- Modify: `lib/services/sync_engine.dart`
- Modify: `lib/bootstrap.dart`
- Create: `test/services/sync_engine_trigger_test.dart`

**Interfaces:**
- Consumes: `SyncEngine` (Tasks 8–9), `SupabaseSnapshotRemote` (Task 11), `RestampService` (Task 10), `authStateProvider` + `supabaseAuthProvider` (Task 4), `connectivity_plus`.
- Produces:
  - `snapshotRemoteProvider` → `SnapshotRemote`.
  - `syncEngineProvider` → `SyncEngine`.
  - `Future<void> syncNow(String userId)` on `SyncEngine` (push then pull).
  - A `SyncController` (provider) that listens to `authStateProvider`: on login → run `RestampService.restampIfNeeded` then `syncNow`; subscribes to connectivity + app-lifecycle to re-run `syncNow`; on logout → stop.

- [ ] **Step 1: Add `syncNow` to `SyncEngine` + a trigger test**

Add to `lib/services/sync_engine.dart`:

```dart
  Future<void> syncNow(String userId) async {
    await pushPending();
    await pullSince(userId);
  }
```

`test/services/sync_engine_trigger_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';
import 'package:pauz/services/sync_engine.dart';

void main() {
  test('syncNow pushes local then pulls remote', () async {
    Hive.init('./.dart_tool/hive_trig_test');
    final box = await Hive.openBox<String>('trig');
    final db = AppDatabase(NativeDatabase.memory());
    final remote = FakeSnapshotRemote();
    final engine = SyncEngine(db: db, remote: remote, settingsBox: box, now: () => 1);

    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 'local', userId: 'u', task: 'L', createdAt: 1, updatedAt: 1));
    await db.enqueue(SyncQueueCompanion.insert(
      operation: 'insert', syncTableName: 'snapshots', rowId: 'local',
      payload: '{}', createdAt: 1));
    await remote.upsert(const RemoteSnapshot(
      id: 'remote', userId: 'u', task: 'R', tags: [], linksJson: '[]',
      status: 'active', createdAt: 1, updatedAt: 5));

    await engine.syncNow('u');

    expect(remote.store.containsKey('local'), isTrue); // pushed
    expect(await db.getSnapshotById('remote'), isNotNull); // pulled
    await db.close();
    await Hive.deleteFromDisk();
  });
}
```

- [ ] **Step 2: Run the trigger test (fails until `syncNow` exists, then passes)**

Run: `fvm flutter test test/services/sync_engine_trigger_test.dart`
Expected: after adding `syncNow`, PASS.

- [ ] **Step 3: Add sync providers + controller to `lib/providers/providers.dart`**

```dart
final snapshotRemoteProvider = Provider<SnapshotRemote>(
  (ref) => SupabaseSnapshotRemote(ref.watch(supabaseClientProvider)),
);

final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(
    db: ref.watch(databaseProvider),
    remote: ref.watch(snapshotRemoteProvider),
    settingsBox: ref.watch(settingsBoxProvider),
  );
});

final restampServiceProvider = Provider<RestampService>((ref) {
  return RestampService(
    db: ref.watch(databaseProvider),
    deviceUser: ref.watch(deviceUserProvider),
    settingsBox: ref.watch(settingsBoxProvider),
  );
});

/// Watches auth; on login re-stamps then syncs and wires triggers. Eager.
final syncControllerProvider = Provider<void>((ref) {
  ref.listen(authStateProvider, (prev, next) async {
    final user = next.valueOrNull;
    if (user == null) return; // logged out: stay offline, sync idle
    await ref.read(restampServiceProvider).restampIfNeeded(user.id);
    await ref.read(syncEngineProvider).syncNow(user.id);
  }, fireImmediately: true);
});
```

Add imports for `sync_engine.dart`, `restamp_service.dart`, `snapshot_remote.dart`, `supabase_snapshot_remote.dart`.

> Connectivity + app-lifecycle triggers: wire a `ConnectivityListener` + `WidgetsBindingObserver` inside `syncControllerProvider` (or a small `SyncTriggers` class) that calls `ref.read(syncEngineProvider).syncNow(currentUserId)` when connectivity returns / app resumes, only while a session exists. Keep it null-safe: read `ref.read(supabaseAuthProvider).currentUserId` and skip when null.

- [ ] **Step 4: Activate the controller in `bootstrap`**

In `lib/bootstrap.dart` `PauzApp.build`, add `ref.watch(syncControllerProvider);` (eagerly start the listener) before returning `MaterialApp.router`.

- [ ] **Step 5: Analyze + full suite**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no analyzer issues; all tests pass.

- [ ] **Step 6: Commit**

```bash
git add lib/providers/providers.dart lib/services/sync_engine.dart lib/bootstrap.dart test/services/sync_engine_trigger_test.dart
git commit -m "feat: sync wiring — providers, syncNow, login-triggered sync"
```

---

## Task 13: Auth screen + Settings screen + routes + ARB

**Files:**
- Create: `lib/features/auth/auth_screen.dart`
- Create: `lib/features/settings/settings_screen.dart`
- Modify: `lib/app/router.dart`
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb`
- Create: `test/features/auth_screen_test.dart`

**Interfaces:**
- Consumes: `supabaseAuthProvider` (Task 4), `authStateProvider` (Task 4), `AppColors`, `AppLocalizations`, go_router.
- Produces: `AuthScreen` (`/auth`); real `SettingsScreen` replacing the router placeholder. New ARB keys (identical in both files): `authContinueGoogle`, `authContinueApple`, `authTagline`, `authError`, `settingsSignInToSync`, `settingsSignedInAs`, `settingsSyncOn`, `settingsSyncOff`, `settingsSignOut`.

- [ ] **Step 1: Add ARB keys (both files, identical sets)**

`app_en.arb`:

```json
  "authContinueGoogle": "Continue with Google",
  "authContinueApple": "Continue with Apple",
  "authTagline": "Pause the chaos.\nResume with clarity.",
  "authError": "Sign-in failed. Please try again.",
  "settingsSignInToSync": "Sign in to sync",
  "settingsSignedInAs": "Signed in as {name}",
  "@settingsSignedInAs": { "placeholders": { "name": {} } },
  "settingsSyncOn": "Sync is on",
  "settingsSyncOff": "Sync is off",
  "settingsSignOut": "Sign out"
```

`app_vi.arb`:

```json
  "authContinueGoogle": "Tiếp tục với Google",
  "authContinueApple": "Tiếp tục với Apple",
  "authTagline": "Tạm dừng hỗn loạn.\nTiếp tục với sự rõ ràng.",
  "authError": "Đăng nhập thất bại. Vui lòng thử lại.",
  "settingsSignInToSync": "Đăng nhập để đồng bộ",
  "settingsSignedInAs": "Đã đăng nhập: {name}",
  "@settingsSignedInAs": { "placeholders": { "name": {} } },
  "settingsSyncOn": "Đồng bộ đang bật",
  "settingsSyncOff": "Đồng bộ đang tắt",
  "settingsSignOut": "Đăng xuất"
```

Run: `fvm flutter gen-l10n` → confirm getters exist.

- [ ] **Step 2: Write the failing Auth screen widget test**

`test/features/auth_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pauz/features/auth/auth_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';

void main() {
  testWidgets('auth screen shows both provider buttons', (tester) async {
    await tester.pumpWidget(ProviderScope(child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const AuthScreen(),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth_google')), findsOneWidget);
    expect(find.byKey(const Key('auth_apple')), findsOneWidget);
  });
}
```

- [ ] **Step 3: Run to verify it fails**

Run: `fvm flutter test test/features/auth_screen_test.dart`
Expected: FAIL — `auth_screen.dart` not found.

- [ ] **Step 4: Create `lib/features/auth/auth_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _error = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _error = false);
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final auth = ref.read(supabaseAuthProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              Text('Pauz', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: AppColors.primary)),
              const SizedBox(height: 10),
              Text(t.authTagline, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const Spacer(),
              if (_error) ...[
                Text(t.authError, style: const TextStyle(color: Color(0xFFB7472A))),
                const SizedBox(height: 12),
              ],
              FilledButton(
                key: const Key('auth_apple'),
                onPressed: () => _run(auth.signInWithApple),
                child: Text(t.authContinueApple),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                key: const Key('auth_google'),
                onPressed: () => _run(auth.signInWithGoogle),
                child: Text(t.authContinueGoogle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: Run to verify it passes**

Run: `fvm flutter test test/features/auth_screen_test.dart`
Expected: PASS.

- [ ] **Step 6: Create `lib/features/settings/settings_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final user = ref.watch(authStateProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(t.navSettings)),
      body: ListView(
        children: [
          if (user == null)
            ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(t.settingsSignInToSync),
              subtitle: Text(t.settingsSyncOff),
              onTap: () => context.go('/auth'),
            )
          else ...[
            ListTile(
              leading: const Icon(Icons.cloud_done_outlined),
              title: Text(t.settingsSignedInAs(
                  user.userMetadata?['full_name'] as String? ?? user.email ?? user.id)),
              subtitle: Text(t.settingsSyncOn),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(t.settingsSignOut),
              onTap: () => ref.read(supabaseAuthProvider).signOut(),
            ),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 7: Wire routes in `lib/app/router.dart`**

Add import for `auth_screen.dart` + `settings_screen.dart`. Replace the Settings branch placeholder with `SettingsScreen`, and add a top-level `/auth` route:

```dart
          StatefulShellBranch(routes: [
            GoRoute(path: '/settings', builder: (c, s) => const SettingsScreen()),
          ]),
```

```dart
      GoRoute(path: '/auth', builder: (c, s) => const AuthScreen()),
```

- [ ] **Step 8: Analyze + full suite**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no issues; all tests pass.

- [ ] **Step 9: Commit**

```bash
git add lib/features/auth/ lib/features/settings/ lib/app/router.dart lib/l10n/ test/features/auth_screen_test.dart
git commit -m "feat: auth screen + real settings screen + routes"
```

---

## Task 14: iOS 3-scheme flavors + URL scheme + Apple Sign In

**Files:**
- Create: `ios/Flutter/Dev.xcconfig`, `ios/Flutter/QC.xcconfig`, `ios/Flutter/Prod.xcconfig`
- Modify: `ios/Runner/Info.plist`
- Manual (Xcode): schemes + Apple Sign In capability

**Interfaces:**
- Consumes: entry points `lib/main_dev.dart` etc. (Phase 1).
- Produces: 3 iOS schemes with bundle IDs `app.pauz.dev`/`app.pauz.qc`/`app.pauz`; `pauz://` URL scheme registered; Apple Sign In capability.

> **Verification note:** xcconfigs + `Info.plist` are scripted. **Xcode scheme creation + capability + per-config bundle IDs are manual** (pbxproj edits are fragile to script). This task's automated gate is the file writes + `fvm flutter analyze`. The scheme/build verification (`fvm flutter build ios --flavor dev -t lib/main_dev.dart --dart-define-from-file=env/dev.json`) is **user-verified in Xcode/CLI**. Mark DONE_WITH_CONCERNS noting the manual steps remain for the user.

- [ ] **Step 1: Create the three xcconfigs**

`ios/Flutter/Dev.xcconfig`:

```
#include "Generated.xcconfig"
PRODUCT_BUNDLE_IDENTIFIER = app.pauz.dev
DISPLAY_NAME = Pauz Dev
```

`ios/Flutter/QC.xcconfig`:

```
#include "Generated.xcconfig"
PRODUCT_BUNDLE_IDENTIFIER = app.pauz.qc
DISPLAY_NAME = Pauz QC
```

`ios/Flutter/Prod.xcconfig`:

```
#include "Generated.xcconfig"
PRODUCT_BUNDLE_IDENTIFIER = app.pauz
DISPLAY_NAME = Pauz
```

- [ ] **Step 2: Register the `pauz` URL scheme + display name in `ios/Runner/Info.plist`**

Add inside the top-level `<dict>`:

```xml
	<key>CFBundleDisplayName</key>
	<string>$(DISPLAY_NAME)</string>
	<key>CFBundleURLTypes</key>
	<array>
		<dict>
			<key>CFBundleTypeRole</key>
			<string>Editor</string>
			<key>CFBundleURLName</key>
			<string>app.pauz</string>
			<key>CFBundleURLSchemes</key>
			<array>
				<string>pauz</string>
			</array>
		</dict>
	</array>
```

- [ ] **Step 3: Analyze (Dart side unaffected)**

Run: `fvm flutter analyze`
Expected: no issues.

- [ ] **Step 4: Document the manual Xcode steps (write to the report, do not skip)**

The implementer records these exact steps for the user (and performs them if running in an environment with Xcode + the user's Apple account; otherwise hands off):

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Project → Info → Configurations: duplicate Debug/Release into `Debug-dev/qc/prod` and `Release-dev/qc/prod`; assign `Dev.xcconfig`/`QC.xcconfig`/`Prod.xcconfig` to each.
3. Product → Scheme → Manage Schemes: create `dev`, `qc`, `prod` schemes, each mapped to its configurations; set the run executable arguments to the matching entry point via the Flutter "flavor" (or use `flutter build ios --flavor`).
4. Signing & Capabilities → + Capability → **Sign in with Apple** (for each config/target as needed).
5. Verify: `fvm flutter build ios --flavor dev -t lib/main_dev.dart --dart-define-from-file=env/dev.json --no-codesign`.

- [ ] **Step 5: Commit (scripted files)**

```bash
git add ios/Flutter/Dev.xcconfig ios/Flutter/QC.xcconfig ios/Flutter/Prod.xcconfig ios/Runner/Info.plist
git commit -m "build: ios xcconfigs + pauz url scheme (schemes/capability manual)"
```

---

## Self-Review

**Spec coverage:**
- §4 Backend/env → Tasks 1 (env/deps), 2 (migration), 3 (init).
- §5 Auth → Tasks 4 (wrapper/providers), 13 (screens/routes).
- §6 Re-stamp → Task 10 (+ §6 wiring on login in Task 12).
- §7 iOS flavors → Task 14 (scripted + manual steps flagged).
- §8 Sync engine → Tasks 6 (db methods), 7 (remote interface/fake/merge), 8 (push), 9 (pull/watermark), 11 (real remote), 12 (wiring/triggers).
- §9 Error handling → push leaves queued on failure (T8), last-write-wins (T9), auth error state (T13), restamp idempotent (T10), logout idle (T12).
- §10 Testing → unit tests via fake remote + in-memory Drift (T7–T10, T12); migration + real remote + OAuth + iOS = user-verified (T2, T11, T13 OAuth, T14), flagged per task.
- §11 Dependencies → Task 1.
- §12 User-provisioned items → covered by verification notes (T2 hosted/migrate, T11 round-trip, T13 OAuth creds, T14 Xcode).
- §3 identity-at-write-time → Tasks 4 + 5.

**Placeholder scan:** No TBD/TODO. Task 11 intentionally embeds one typo (`r['resumed_at]`) with an explicit instruction to fix it during transcription (forces mapping review); all other code is complete. Task 12's connectivity/lifecycle trigger is described with concrete provider code plus a precise wiring note (read `currentUserId`, skip when null) — implementable without guesswork.

**Type consistency:** `SnapshotRemote`/`RemoteSnapshot` (T7) consumed identically in T8/T9/T11/T12; `RestampService.restampIfNeeded` (T10) called in T12; `SyncEngine` ctor `{db, remote, settingsBox, now}` consistent T8→T12; `resolveCurrentUserId({authUserId, deviceUser})` (T4) used by `currentUserIdResolverProvider` and the repo resolver (T5); `AppDatabase` new methods (T6: getPendingSyncOps/deleteSyncOp/markSnapshotSynced/upsertSnapshotFromRemote/restampUserId; T10: getPendingRestampRows) all used by their consumers.

**Note on verification realism:** Tasks 2, 11, 13 (OAuth), 14 contain steps that cannot be fully verified in a headless environment (Docker stack, live network, real provider credentials, Xcode). Each carries an explicit verification note and the executor must surface them as user-verified rather than claiming done.
