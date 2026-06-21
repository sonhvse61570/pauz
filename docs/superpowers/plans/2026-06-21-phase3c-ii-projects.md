# Phase 3C-ii — Projects (with sync) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Group snapshots into user-defined Projects (name + colour) with create/rename/delete, assignment, a timeline filter, and full multi-device sync mirroring the snapshot sync.

**Architecture:** A new local Drift `Projects` table (schema v2 migration) + `ProjectRepository`; a `ProjectRemote` (Supabase + fake) mirroring `SnapshotRemote`; the core `SyncEngine` extended to route the existing `SyncQueue.table_name` to the right remote and to pull projects on their own watermark; UI for a projects screen, a picker in the create form, a detail chip, and a timeline filter.

**Tech Stack:** Flutter, Riverpod, Drift, Supabase, gen-l10n.

## Global Constraints

- Flutter 3.44.2 (`.fvmrc`), Dart `^3.12.2`. All artifacts in English; Vietnamese only in `app_vi.arb` values.
- Mirror the established pattern: pure/data unit + interface + fake + real adapter, each unit-tested; thin Supabase adapter not unit-tested.
- Sync queue ops carry `syncTableName`; `'projects'` routes to `ProjectRemote`, everything else keeps the current snapshot path. Queue stays oldest-first (a project is enqueued before any snapshot that references it, satisfying the remote FK).
- Projects pull uses a separate Hive watermark key `projects_watermark`; snapshots keep `sync_watermark`. `syncNow` = push → pull projects → pull snapshots.
- Deleting a project nulls affected snapshots' `projectId` locally (bump `updatedAt`, mark unsynced) and enqueues their updates; matches the remote FK `on delete set null`.
- Colour default `#534AB7`. Re-stamping device-id projects to the auth id on login is OUT OF SCOPE.
- CI gate (keep green): `dart format --set-exit-if-changed`, `flutter analyze --fatal-infos`, `flutter test`, and the `build-android` job.
- Work on branch `feature/3c-ii-projects` (already created off `develop`); final PR targets `develop`.

---

### Task 1: Projects table + schema v2 migration

**Files:**
- Modify: `lib/data/local/database.dart`
- Regenerate: `lib/data/local/database.g.dart` (via build_runner)
- Test: `test/data/projects_migration_test.dart`

**Interfaces:**
- Produces: `Projects` table → generated `Project` data class + `ProjectsCompanion`; `AppDatabase.schemaVersion == 2` with a `MigrationStrategy` that creates the `Projects` table on upgrade from 1.

- [ ] **Step 1: Add the table + migration to `database.dart`**

Add the table class (after `SyncQueue`):

```dart
class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get color => text().withDefault(const Constant('#534AB7'))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
```

Change the annotation to include it:

```dart
@DriftDatabase(tables: [Snapshots, SyncQueue, Projects])
```

Bump the version and add the migration (replace the existing `int get schemaVersion => 1;`):

```dart
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(projects);
    },
  );
```

- [ ] **Step 2: Regenerate Drift code**

Run: `dart run build_runner build --delete-conflicting-outputs`
Expected: `database.g.dart` regenerates with `Project`, `ProjectsCompanion`, and the `projects` table accessor; no errors.

- [ ] **Step 3: Write the migration test**

```dart
// test/data/projects_migration_test.dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  test('v2 database has a usable projects table', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1',
        userId: 'u',
        name: 'Pauz',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    final got = await db.getProjectById('p1');
    expect(got?.name, 'Pauz');
    expect(got?.color, '#534AB7');
  });
}
```

(This test depends on the methods added in Task 2; run it at the end of Task 2.)

- [ ] **Step 4: Verify codegen + analyze**

Run: `flutter analyze --fatal-infos`
Expected: "No issues found!" (the generated `projects` accessor + `Project` type resolve).

- [ ] **Step 5: Commit**

```bash
git add lib/data/local/database.dart lib/data/local/database.g.dart test/data/projects_migration_test.dart
git commit -m "feat(db): projects table + schema v2 migration"
```

---

### Task 2: Project DB methods

**Files:**
- Modify: `lib/data/local/database.dart`
- Test: `test/data/projects_db_test.dart`

**Interfaces:**
- Consumes: `Projects` table (Task 1).
- Produces on `AppDatabase`: `Stream<List<Project>> watchProjects()`, `Future<Project?> getProjectById(String)`, `Future<void> insertProject(ProjectsCompanion)`, `Future<void> updateProjectRow(ProjectsCompanion)`, `Future<void> deleteProjectRow(String id)`, `Future<void> upsertProjectFromRemote(ProjectsCompanion)`, `Future<void> markProjectSynced(String id)`, `Future<List<String>> clearSnapshotsProject(String projectId, int now)`.

- [ ] **Step 1: Write the failing test**

```dart
// test/data/projects_db_test.dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  ProjectsCompanion proj(String id, String name) => ProjectsCompanion.insert(
    id: id,
    userId: 'u',
    name: name,
    createdAt: 1,
    updatedAt: 1,
  );

  test('insert + getProjectById round-trips', () async {
    await db.insertProject(proj('p1', 'A'));
    expect((await db.getProjectById('p1'))?.name, 'A');
  });

  test('clearSnapshotsProject nulls projectId and returns affected ids', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 's1',
        userId: 'u',
        task: 't',
        projectId: const Value('p1'),
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    final ids = await db.clearSnapshotsProject('p1', 9000);
    expect(ids, ['s1']);
    final s = await db.getSnapshotById('s1');
    expect(s?.projectId, isNull);
    expect(s?.updatedAt, 9000);
    expect(s?.isSynced, isFalse);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/data/projects_db_test.dart`
Expected: FAIL — `insertProject` / `clearSnapshotsProject` not defined.

- [ ] **Step 3: Add the methods** (inside `AppDatabase`, after the snapshot methods)

```dart
  Stream<List<Project>> watchProjects() =>
      (select(projects)..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();

  Future<Project?> getProjectById(String id) =>
      (select(projects)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> insertProject(ProjectsCompanion c) => into(projects).insert(c);

  Future<void> updateProjectRow(ProjectsCompanion c) =>
      update(projects).replace(c);

  Future<void> deleteProjectRow(String id) =>
      (delete(projects)..where((t) => t.id.equals(id))).go();

  Future<void> upsertProjectFromRemote(ProjectsCompanion c) =>
      into(projects).insertOnConflictUpdate(c);

  Future<void> markProjectSynced(String id) =>
      (update(projects)..where((t) => t.id.equals(id)))
          .write(const ProjectsCompanion(isSynced: Value(true)));

  /// Nulls [projectId] on its snapshots (bump updatedAt, mark unsynced) and
  /// returns the affected snapshot ids so the caller can enqueue their sync.
  Future<List<String>> clearSnapshotsProject(String projectId, int now) async {
    final rows = await (select(
      snapshots,
    )..where((t) => t.projectId.equals(projectId))).get();
    await (update(snapshots)..where((t) => t.projectId.equals(projectId))).write(
      SnapshotsCompanion(
        projectId: const Value(null),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
    return rows.map((r) => r.id).toList();
  }
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/data/projects_db_test.dart test/data/projects_migration_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/local/database.dart test/data/projects_db_test.dart
git commit -m "feat(db): project query/mutate methods + clearSnapshotsProject"
```

---

### Task 3: ProjectRemote interface + fake

**Files:**
- Create: `lib/data/remote/project_remote.dart`

**Interfaces:**
- Produces: `RemoteProject` (id, userId, name, color, createdAt, updatedAt); abstract `ProjectRemote` (`upsert`, `deleteById`, `fetchUpdatedSince(int, String)`); `FakeProjectRemote`.

- [ ] **Step 1: Write the file** (mirrors `snapshot_remote.dart`; interface + fake together)

```dart
// lib/data/remote/project_remote.dart
class RemoteProject {
  const RemoteProject({
    required this.id,
    required this.userId,
    required this.name,
    this.color = '#534AB7',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final String color;
  final int createdAt;
  final int updatedAt;
}

abstract class ProjectRemote {
  Future<void> upsert(RemoteProject p);
  Future<void> deleteById(String id);
  Future<List<RemoteProject>> fetchUpdatedSince(int sinceMillis, String userId);
}

class FakeProjectRemote implements ProjectRemote {
  final Map<String, RemoteProject> store = {};
  final List<RemoteProject> upserts = [];
  bool throwOnUpsert = false;

  @override
  Future<void> upsert(RemoteProject p) async {
    if (throwOnUpsert) throw Exception('network');
    store[p.id] = p;
    upserts.add(p);
  }

  @override
  Future<void> deleteById(String id) async => store.remove(id);

  @override
  Future<List<RemoteProject>> fetchUpdatedSince(
    int sinceMillis,
    String userId,
  ) async {
    return store.values
        .where((p) => p.userId == userId && p.updatedAt > sinceMillis)
        .toList();
  }
}
```

- [ ] **Step 2: Verify**

Run: `flutter analyze --fatal-infos lib/data/remote/project_remote.dart`
Expected: "No issues found!".

- [ ] **Step 3: Commit**

```bash
git add lib/data/remote/project_remote.dart
git commit -m "feat: project remote interface + fake"
```

---

### Task 4: SupabaseProjectRemote

**Files:**
- Create: `lib/data/remote/supabase_project_remote.dart`

**Interfaces:**
- Consumes: `ProjectRemote`/`RemoteProject` (Task 3), `SupabaseClient`.
- Produces: `SupabaseProjectRemote(SupabaseClient)`.

- [ ] **Step 1: Write the file** (mirrors `supabase_snapshot_remote.dart`; table `projects`, columns `id/user_id/name/color/created_at/updated_at`)

```dart
// lib/data/remote/supabase_project_remote.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'project_remote.dart';

class SupabaseProjectRemote implements ProjectRemote {
  SupabaseProjectRemote(this._client);
  final SupabaseClient _client;

  static const _table = 'projects';

  String _iso(int millis) =>
      DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toIso8601String();
  int _millis(String iso) => DateTime.parse(iso).millisecondsSinceEpoch;

  Map<String, dynamic> _toRow(RemoteProject p) => {
    'id': p.id,
    'user_id': p.userId,
    'name': p.name,
    'color': p.color,
    'created_at': _iso(p.createdAt),
    'updated_at': _iso(p.updatedAt),
  };

  RemoteProject _fromRow(Map<String, dynamic> r) => RemoteProject(
    id: r['id'] as String,
    userId: r['user_id'] as String,
    name: r['name'] as String,
    color: (r['color'] as String?) ?? '#534AB7',
    createdAt: _millis(r['created_at'] as String),
    updatedAt: _millis(r['updated_at'] as String),
  );

  @override
  Future<void> upsert(RemoteProject p) =>
      _client.from(_table).upsert(_toRow(p));

  @override
  Future<void> deleteById(String id) =>
      _client.from(_table).delete().eq('id', id);

  @override
  Future<List<RemoteProject>> fetchUpdatedSince(
    int sinceMillis,
    String userId,
  ) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .gt('updated_at', _iso(sinceMillis));
    return (rows as List)
        .map((r) => _fromRow(r as Map<String, dynamic>))
        .toList();
  }
}
```

- [ ] **Step 2: Verify**

Run: `flutter analyze --fatal-infos`
Expected: "No issues found!".

- [ ] **Step 3: Commit**

```bash
git add lib/data/remote/supabase_project_remote.dart
git commit -m "feat: supabase project remote adapter"
```

---

### Task 5: Remote migration — projects.updated_at

**Files:**
- Create: `supabase/migrations/0002_projects_updated_at.sql`

**Interfaces:**
- Produces: `projects.updated_at` column + a bump-on-update trigger on the Supabase side.

- [ ] **Step 1: Write the migration** (mirrors the snapshots `updated_at` trigger style from `0001`)

```sql
-- supabase/migrations/0002_projects_updated_at.sql
alter table projects
  add column if not exists updated_at timestamptz default now();

create or replace function set_projects_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists projects_set_updated_at on projects;
create trigger projects_set_updated_at
  before update on projects
  for each row execute function set_projects_updated_at();
```

- [ ] **Step 2: Verify SQL is well-formed**

Run: `test -f supabase/migrations/0002_projects_updated_at.sql && echo OK`
Expected: `OK`. (The migration is applied to the live Supabase projects by the user — see the report note below; this task only adds the file.)

- [ ] **Step 3: Commit**

```bash
git add supabase/migrations/0002_projects_updated_at.sql
git commit -m "feat(db): remote migration — projects.updated_at + trigger"
```

> **USER-VERIFY:** apply `0002` to both Supabase projects (`supabase db push`, or paste in the SQL editor) before projects sync works end-to-end. Note this in the task report.

---

### Task 6: SyncEngine — route push by table + pull projects

**Files:**
- Modify: `lib/services/sync_engine.dart`
- Test: `test/services/sync_engine_projects_test.dart`

**Interfaces:**
- Consumes: `ProjectRemote`/`RemoteProject` (Task 3), the project DB methods (Task 2).
- Produces: `SyncEngine` constructor gains `required ProjectRemote projectRemote`; `pushPending` routes `'projects'` ops to the project remote; `pullProjectsSince(String userId)` with a `projects_watermark`; `syncNow` pulls projects before snapshots.

- [ ] **Step 1: Write the failing test**

```dart
// test/services/sync_engine_projects_test.dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/remote/project_remote.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';
import 'package:pauz/services/sync_engine.dart';

void main() {
  late AppDatabase db;
  late Box<String> box;
  late FakeSnapshotRemote snapRemote;
  late FakeProjectRemote projRemote;
  late SyncEngine engine;

  setUp(() async {
    Hive.init('./.dart_tool/hive_sync_proj_test');
    box = await Hive.openBox<String>('syncproj');
    await box.clear();
    db = AppDatabase(NativeDatabase.memory());
    snapRemote = FakeSnapshotRemote();
    projRemote = FakeProjectRemote();
    engine = SyncEngine(
      db: db,
      remote: snapRemote,
      projectRemote: projRemote,
      settingsBox: box,
    );
  });
  tearDown(() async {
    await db.close();
    await box.clear();
  });

  test('pushPending routes a project op to the project remote', () async {
    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1',
        userId: 'u',
        name: 'A',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    await db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'insert',
        syncTableName: 'projects',
        rowId: 'p1',
        payload: '{}',
        createdAt: 1,
      ),
    );
    await engine.pushPending();
    expect(projRemote.upserts.map((p) => p.id), ['p1']);
    expect(snapRemote.upserts, isEmpty);
    expect(await db.getPendingSyncOps(), isEmpty);
  });

  test('pullProjectsSince inserts remote projects and advances its watermark', () async {
    projRemote.store['p2'] = const RemoteProject(
      id: 'p2',
      userId: 'u',
      name: 'B',
      createdAt: 1,
      updatedAt: 50,
    );
    await engine.pullProjectsSince('u');
    expect((await db.getProjectById('p2'))?.name, 'B');
    expect(box.get('projects_watermark'), '50');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/sync_engine_projects_test.dart`
Expected: FAIL — `projectRemote` param / `pullProjectsSince` not defined.

- [ ] **Step 3: Modify `sync_engine.dart`**

Add the import:

```dart
import '../data/remote/project_remote.dart';
```

Add the watermark key constant near `_watermarkKey`:

```dart
const _projectsWatermarkKey = 'projects_watermark';
```

Add the `projectRemote` to the constructor + field:

```dart
  SyncEngine({
    required AppDatabase db,
    required SnapshotRemote remote,
    required ProjectRemote projectRemote,
    required Box<String> settingsBox,
  }) : _db = db,
       _remote = remote,
       _projectRemote = projectRemote,
       _box = settingsBox;

  final AppDatabase _db;
  final SnapshotRemote _remote;
  final ProjectRemote _projectRemote;
  final Box<String> _box;
```

Add the projects watermark accessors (next to the snapshot ones):

```dart
  int get projectsWatermark =>
      int.tryParse(_box.get(_projectsWatermarkKey) ?? '0') ?? 0;
  set projectsWatermark(int v) => _box.put(_projectsWatermarkKey, v.toString());
```

Add a project mapper (next to `_toRemote`):

```dart
  RemoteProject _projectToRemote(Project p) => RemoteProject(
    id: p.id,
    userId: p.userId,
    name: p.name,
    color: p.color,
    createdAt: p.createdAt,
    updatedAt: p.updatedAt,
  );

  ProjectsCompanion _projectFromRemote(RemoteProject r) =>
      ProjectsCompanion.insert(
        id: r.id,
        userId: r.userId,
        name: r.name,
        color: Value(r.color),
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        isSynced: const Value(true),
      );
```

Replace the body of `pushPending` to route by table:

```dart
  Future<void> pushPending() async {
    final ops = await _db.getPendingSyncOps();
    for (final op in ops) {
      try {
        if (op.syncTableName == 'projects') {
          if (op.operation == 'delete') {
            await _projectRemote.deleteById(op.rowId);
          } else {
            final row = await _db.getProjectById(op.rowId);
            if (row != null) {
              await _projectRemote.upsert(_projectToRemote(row));
              await _db.markProjectSynced(op.rowId);
            }
          }
        } else {
          if (op.operation == 'delete') {
            await _remote.deleteById(op.rowId);
          } else {
            final row = await _db.getSnapshotById(op.rowId);
            if (row != null) await _remote.upsert(_toRemote(row));
          }
          if (op.operation != 'delete') await _db.markSnapshotSynced(op.rowId);
        }
        await _db.deleteSyncOp(op.id);
      } catch (_) {
        return; // keep this and subsequent ops queued; retry later
      }
    }
  }
```

Add `pullProjectsSince` (next to `pullSince`):

```dart
  Future<void> pullProjectsSince(String userId) async {
    final remotes = await _projectRemote.fetchUpdatedSince(
      projectsWatermark,
      userId,
    );
    var maxSeen = projectsWatermark;
    for (final r in remotes) {
      final local = await _db.getProjectById(r.id);
      if (remoteWins(r.updatedAt, local?.updatedAt ?? -1)) {
        await _db.upsertProjectFromRemote(_projectFromRemote(r));
      }
      if (r.updatedAt > maxSeen) maxSeen = r.updatedAt;
    }
    projectsWatermark = maxSeen;
  }
```

Update `syncNow` to pull projects before snapshots:

```dart
  Future<void> syncNow(String userId) async {
    await pushPending();
    await pullProjectsSince(userId);
    await pullSince(userId);
  }
```

- [ ] **Step 4: Run the test + suite**

Run: `flutter test test/services/sync_engine_projects_test.dart`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: new test passes; analyze clean; full suite green (existing sync tests must update their `SyncEngine(...)` constructions — see note).

> If existing `SyncEngine(...)` test constructions now fail to compile (missing `projectRemote:`), add `projectRemote: FakeProjectRemote()` to each — this is expected and part of this task.

- [ ] **Step 5: Commit**

```bash
git add lib/services/sync_engine.dart test/services/sync_engine_projects_test.dart test/services/
git commit -m "feat(sync): route push by table + pull projects on own watermark"
```

---

### Task 7: ProjectRepository

**Files:**
- Create: `lib/data/repositories/project_repository.dart`
- Test: `test/data/project_repository_test.dart`

**Interfaces:**
- Consumes: `AppDatabase` project methods (Task 2), `currentUserIdResolverProvider`-style `Future<String> Function()`.
- Produces: `ProjectRepository(AppDatabase, {required Future<String> Function() resolveUserId, int Function()? now})` with `Future<String> create({required String name, String color})`, `Future<void> rename(String id, String name)`, `Future<void> delete(String id)`, `Stream<List<Project>> watchAll()`.

- [ ] **Step 1: Write the failing test**

```dart
// test/data/project_repository_test.dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/repositories/project_repository.dart';

void main() {
  late AppDatabase db;
  late ProjectRepository repo;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ProjectRepository(db, resolveUserId: () async => 'u', now: () => 100);
  });
  tearDown(() => db.close());

  test('create stores a project and enqueues a project insert', () async {
    final id = await repo.create(name: 'Pauz');
    expect((await db.getProjectById(id))?.userId, 'u');
    final ops = await db.getPendingSyncOps();
    expect(ops.single.syncTableName, 'projects');
    expect(ops.single.operation, 'insert');
    expect(ops.single.rowId, id);
  });

  test('delete nulls assigned snapshots and enqueues project delete + snapshot updates', () async {
    final id = await repo.create(name: 'P');
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 's1',
        userId: 'u',
        task: 't',
        projectId: Value(id),
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    await repo.delete(id);

    expect(await db.getProjectById(id), isNull);
    expect((await db.getSnapshotById('s1'))?.projectId, isNull);
    final ops = await db.getPendingSyncOps();
    expect(
      ops.any((o) => o.syncTableName == 'projects' && o.operation == 'delete' && o.rowId == id),
      isTrue,
    );
    expect(
      ops.any((o) => o.syncTableName == 'snapshots' && o.rowId == 's1'),
      isTrue,
    );
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/data/project_repository_test.dart`
Expected: FAIL — `ProjectRepository` not defined.

- [ ] **Step 3: Write the implementation**

```dart
// lib/data/repositories/project_repository.dart
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/database.dart';

class ProjectRepository {
  ProjectRepository(
    this._db, {
    required Future<String> Function() resolveUserId,
    int Function()? now,
  }) : _resolveUserId = resolveUserId,
       _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final Future<String> Function() _resolveUserId;
  final int Function() _now;
  static const _uuid = Uuid();

  Stream<List<Project>> watchAll() => _db.watchProjects();

  Future<String> create({required String name, String color = '#534AB7'}) async {
    final id = _uuid.v4();
    final userId = await _resolveUserId();
    final ts = _now();
    await _db.insertProject(
      ProjectsCompanion.insert(
        id: id,
        userId: userId,
        name: name,
        color: Value(color),
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    await _enqueue('insert', id, ts);
    return id;
  }

  Future<void> rename(String id, String name) async {
    final existing = await _db.getProjectById(id);
    if (existing == null) return;
    final ts = _now();
    await _db.updateProjectRow(
      existing
          .copyWith(name: name, updatedAt: ts, isSynced: false)
          .toCompanion(true),
    );
    await _enqueue('update', id, ts);
  }

  Future<void> delete(String id) async {
    final ts = _now();
    final affected = await _db.clearSnapshotsProject(id, ts);
    for (final snapId in affected) {
      await _db.enqueue(
        SyncQueueCompanion.insert(
          operation: 'update',
          syncTableName: 'snapshots',
          rowId: snapId,
          payload: '{}',
          createdAt: ts,
        ),
      );
    }
    await _db.deleteProjectRow(id);
    await _enqueue('delete', id, ts);
  }

  Future<void> _enqueue(String operation, String rowId, int ts) {
    return _db.enqueue(
      SyncQueueCompanion.insert(
        operation: operation,
        syncTableName: 'projects',
        rowId: rowId,
        payload: '{}',
        createdAt: ts,
      ),
    );
  }
}
```

- [ ] **Step 4: Run the test + suite**

Run: `flutter test test/data/project_repository_test.dart`
Then: `flutter analyze --fatal-infos`
Expected: PASS; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib/data/repositories/project_repository.dart test/data/project_repository_test.dart
git commit -m "feat: project repository (CRUD + delete-cascade enqueue)"
```

---

### Task 8: Providers wiring

**Files:**
- Modify: `lib/providers/providers.dart`
- Test: `test/data/project_providers_test.dart`

**Interfaces:**
- Consumes: `ProjectRemote`/`SupabaseProjectRemote` (Tasks 3-4), `ProjectRepository` (Task 7), `currentUserIdResolverProvider`, `supabaseClientProvider`, `databaseProvider`.
- Produces: `projectRemoteProvider`, `projectRepositoryProvider`, `projectsProvider` (`StreamProvider.autoDispose<List<Project>>`), `projectFilterProvider` (`NotifierProvider<ProjectFilterNotifier, String?>`); the existing `syncEngineProvider` now passes `projectRemote`.

- [ ] **Step 1: Write the failing test**

```dart
// test/data/project_providers_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  test('projectFilterProvider defaults to null and updates', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(projectFilterProvider), isNull);
    c.read(projectFilterProvider.notifier).set('p1');
    expect(c.read(projectFilterProvider), 'p1');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/data/project_providers_test.dart`
Expected: FAIL — `projectFilterProvider` not defined.

- [ ] **Step 3: Add providers** (in `lib/providers/providers.dart`)

Add imports (with the other data imports):

```dart
import '../data/remote/project_remote.dart';
import '../data/remote/supabase_project_remote.dart';
import '../data/repositories/project_repository.dart';
```

Add the providers (place `projectRemoteProvider` near `snapshotRemoteProvider`, and update `syncEngineProvider`):

```dart
final projectRemoteProvider = Provider<ProjectRemote>(
  (ref) => SupabaseProjectRemote(ref.watch(supabaseClientProvider)),
);

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepository(
    ref.watch(databaseProvider),
    resolveUserId: ref.watch(currentUserIdResolverProvider),
  );
});

final projectsProvider = StreamProvider.autoDispose<List<Project>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll(),
);

class ProjectFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? id) => state = id;
}

final projectFilterProvider =
    NotifierProvider<ProjectFilterNotifier, String?>(ProjectFilterNotifier.new);
```

Update `syncEngineProvider` to pass the project remote:

```dart
final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(
    db: ref.watch(databaseProvider),
    remote: ref.watch(snapshotRemoteProvider),
    projectRemote: ref.watch(projectRemoteProvider),
    settingsBox: ref.watch(settingsBoxProvider),
  );
});
```

Add `import '../data/local/database.dart';` only if `Project` isn't already importable there (it is — `Snapshot` is already used, same file).

- [ ] **Step 4: Run the test + suite**

Run: `flutter test test/data/project_providers_test.dart`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: PASS; analyze clean; full suite green.

- [ ] **Step 5: Commit**

```bash
git add lib/providers/providers.dart test/data/project_providers_test.dart
git commit -m "feat: project providers + wire sync engine"
```

---

### Task 9: Projects localization strings

**Files:**
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb`
- Regenerate: `lib/l10n/app_localizations*.dart`

**Interfaces:**
- Produces: `AppLocalizations` getters `projectsTitle`, `projectsManage`, `projectsNew`, `projectName`, `projectDelete`, `projectDeleteConfirm`, `projectNone`, `snapshotProject`, `filterByProject`.

- [ ] **Step 1: Add to `lib/l10n/app_en.arb`**

```json
  "projectsTitle": "Projects",
  "projectsManage": "Manage projects",
  "projectsNew": "New project",
  "projectName": "Project name",
  "projectDelete": "Delete",
  "projectDeleteConfirm": "Delete this project? Its snapshots will keep, with no project.",
  "projectNone": "No project",
  "snapshotProject": "Project",
  "filterByProject": "Filter by project"
```

- [ ] **Step 2: Add to `lib/l10n/app_vi.arb`**

```json
  "projectsTitle": "Dự án",
  "projectsManage": "Quản lý dự án",
  "projectsNew": "Dự án mới",
  "projectName": "Tên dự án",
  "projectDelete": "Xoá",
  "projectDeleteConfirm": "Xoá dự án này? Các snapshot vẫn giữ lại, không thuộc dự án nào.",
  "projectNone": "Không có dự án",
  "snapshotProject": "Dự án",
  "filterByProject": "Lọc theo dự án"
```

- [ ] **Step 3: Regenerate + verify**

Run: `flutter gen-l10n && flutter analyze --fatal-infos`
Expected: regenerates with the 9 getters; "No issues found!".

- [ ] **Step 4: Commit**

```bash
git add lib/l10n/app_en.arb lib/l10n/app_vi.arb lib/l10n/app_localizations*.dart
git commit -m "i18n: projects strings (en, vi)"
```

---

### Task 10: Projects management screen + route + Settings entry

**Files:**
- Create: `lib/features/projects/projects_screen.dart`
- Modify: `lib/app/router.dart` (add `/projects` route)
- Modify: `lib/features/settings/settings_screen.dart` (add a "Manage projects" tile)
- Test: `test/features/projects_screen_test.dart`

**Interfaces:**
- Consumes: `projectsProvider`, `projectRepositoryProvider` (Task 8), the strings (Task 9).
- Produces: `class ProjectsScreen extends ConsumerWidget`.

- [ ] **Step 1: Write the failing widget test**

```dart
// test/features/projects_screen_test.dart
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/repositories/project_repository.dart';
import 'package:pauz/features/projects/projects_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  testWidgets('creates a project from the screen', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = ProjectRepository(db, resolveUserId: () async => 'u');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(repo),
          projectsProvider.overrideWith((ref) => repo.watchAll()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProjectsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('projects_add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('project_name_field')), 'Pauz');
    await tester.tap(find.byKey(const Key('project_save')));
    await tester.pumpAndSettle();

    expect(find.text('Pauz'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/projects_screen_test.dart`
Expected: FAIL — `ProjectsScreen` not found.

- [ ] **Step 3: Create `lib/features/projects/projects_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final projects = ref.watch(projectsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.projectsTitle)),
      floatingActionButton: FloatingActionButton(
        key: const Key('projects_add'),
        onPressed: () => _edit(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: projects.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const SizedBox.shrink(),
        data: (list) => ListView(
          children: [
            for (final p in list)
              ListTile(
                key: Key('project_${p.id}'),
                leading: CircleAvatar(
                  backgroundColor: _parseColor(p.color),
                  radius: 10,
                ),
                title: Text(p.name),
                trailing: IconButton(
                  key: Key('project_delete_${p.id}'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context, ref, p),
                ),
                onTap: () => _edit(context, ref, p),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Project? existing) async {
    final controller = TextEditingController(text: existing?.name ?? '');
    final t = AppLocalizations.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? t.projectsNew : t.projectName),
        content: TextField(
          key: const Key('project_name_field'),
          controller: controller,
          decoration: InputDecoration(hintText: t.projectName),
        ),
        actions: [
          TextButton(
            key: const Key('project_save'),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(t.createSave),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    final repo = ref.read(projectRepositoryProvider);
    if (existing == null) {
      await repo.create(name: name);
    } else {
      await repo.rename(existing.id, name);
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Project p) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(t.projectDeleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.projectNone)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t.projectDelete)),
        ],
      ),
    );
    if (ok == true) await ref.read(projectRepositoryProvider).delete(p.id);
  }
}

Color _parseColor(String hex) {
  final v = hex.replaceFirst('#', '');
  return Color(int.parse('FF$v', radix: 16));
}
```

- [ ] **Step 4: Wire the route + Settings entry**

In `lib/app/router.dart`, add the import:

```dart
import '../features/projects/projects_screen.dart';
```

Add a top-level route (next to `/auth`):

```dart
      GoRoute(path: '/projects', builder: (c, s) => const ProjectsScreen()),
```

In `lib/features/settings/settings_screen.dart`, add a tile (inside the `ListView` children, e.g. after the reminders switch + divider):

```dart
          ListTile(
            key: const Key('settings_projects'),
            leading: const Icon(Icons.folder_outlined),
            title: Text(t.projectsManage),
            onTap: () => context.go('/projects'),
          ),
          const Divider(height: 0),
```

(`context.go` requires `package:go_router/go_router.dart`, already imported in the settings screen.)

- [ ] **Step 5: Run the test + suite**

Run: `flutter test test/features/projects_screen_test.dart`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: PASS; analyze clean; full suite green.

- [ ] **Step 6: Commit**

```bash
git add lib/features/projects/projects_screen.dart lib/app/router.dart lib/features/settings/settings_screen.dart test/features/projects_screen_test.dart
git commit -m "feat: projects management screen + route + settings entry"
```

---

### Task 11: Assign a project in the create form

**Files:**
- Modify: `lib/features/snapshot/widgets/snapshot_form.dart`
- Modify: `lib/features/snapshot/snapshot_create_screen.dart`
- Test: `test/features/snapshot_project_form_test.dart`

**Interfaces:**
- Consumes: `projectsProvider` (Task 8), `Project` (db), the strings (Task 9).
- Produces: `SnapshotDraft` gains `String? projectId`; the form shows a project dropdown; the create screen passes `projectId`.

- [ ] **Step 1: Write the failing widget test**

```dart
// test/features/snapshot_project_form_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Project proj(String id, String name) => Project(
  id: id,
  userId: 'u',
  name: name,
  color: '#534AB7',
  createdAt: 1,
  updatedAt: 1,
  isSynced: false,
);

void main() {
  testWidgets('selecting a project sets draft.projectId', (tester) async {
    late SnapshotDraft captured;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectsProvider.overrideWith((ref) => Stream.value([proj('p1', 'Pauz')])),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SnapshotForm(onSave: (d) => captured = d)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('field_task')), 'Ship');
    await tester.tap(find.byKey(const Key('project_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pauz').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('save_snapshot')));
    await tester.tap(find.byKey(const Key('save_snapshot')));
    await tester.pump();

    expect(captured.projectId, 'p1');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/snapshot_project_form_test.dart`
Expected: FAIL — no `project_dropdown` / `SnapshotDraft.projectId` undefined.

- [ ] **Step 3: Add `projectId` to `SnapshotDraft`** (in `snapshot_form.dart`)

```dart
class SnapshotDraft {
  const SnapshotDraft({
    required this.task,
    this.progress,
    this.nextStep,
    this.tags = const [],
    this.links = const [],
    this.projectId,
  });
  final String task;
  final String? progress;
  final String? nextStep;
  final List<String> tags;
  final List<SnapshotLink> links;
  final String? projectId;
}
```

- [ ] **Step 4: Make `SnapshotForm` a `ConsumerStatefulWidget` and add the dropdown**

Change `SnapshotForm extends StatefulWidget` → `extends ConsumerStatefulWidget`, and `State<SnapshotForm>` → `ConsumerState<SnapshotForm>` (the `createState` return type too). Add the field:

```dart
  String? _projectId;
```

Add `_projectId: _projectId,` to the `SnapshotDraft(...)` built in `_save()`.

In `build`, read projects and insert a dropdown (place it just before the links section):

```dart
        const SizedBox(height: 16),
        _Label(t.snapshotProject),
        ref.watch(projectsProvider).maybeWhen(
          data: (list) => DropdownButton<String?>(
            key: const Key('project_dropdown'),
            isExpanded: true,
            value: _projectId,
            hint: Text(t.projectNone),
            items: [
              DropdownMenuItem(value: null, child: Text(t.projectNone)),
              for (final p in list)
                DropdownMenuItem(value: p.id, child: Text(p.name)),
            ],
            onChanged: (v) => setState(() => _projectId = v),
          ),
          orElse: () => const SizedBox.shrink(),
        ),
```

Add the import `import '../../../providers/providers.dart';` and `import 'package:flutter_riverpod/flutter_riverpod.dart';` to the form file.

- [ ] **Step 5: Pass `projectId` in the create screen**

In `lib/features/snapshot/snapshot_create_screen.dart`, add `projectId: d.projectId,` to the `.create(...)` call (the repository's `create` already accepts a `String? projectId`? — verify; if `SnapshotRepository.create` does not yet take `projectId`, add an optional `String? projectId` param that maps to `SnapshotsCompanion.insert(projectId: Value(projectId))`).

> NOTE for the implementer: check `SnapshotRepository.create`'s signature. If it lacks `projectId`, add `String? projectId` (default null) and thread it into the `SnapshotsCompanion.insert(... projectId: Value(projectId) ...)`. Keep all existing params.

- [ ] **Step 6: Run the test + suite**

Run: `flutter test test/features/snapshot_project_form_test.dart`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: PASS; analyze clean; full suite green.

- [ ] **Step 7: Commit**

```bash
git add lib/features/snapshot/widgets/snapshot_form.dart lib/features/snapshot/snapshot_create_screen.dart lib/data/repositories/snapshot_repository.dart test/features/snapshot_project_form_test.dart
git commit -m "feat: assign a project when creating a snapshot"
```

---

### Task 12: Project chip on detail + timeline filter

**Files:**
- Modify: `lib/features/snapshot/snapshot_detail_screen.dart`
- Modify: `lib/features/timeline/timeline_screen.dart`
- Test: `test/features/timeline_project_filter_test.dart`

**Interfaces:**
- Consumes: `projectsProvider`, `projectFilterProvider` (Task 8), `snapshotByIdProvider`, the strings (Task 9).

- [ ] **Step 1: Write the failing widget test** (timeline filters by selected project)

```dart
// test/features/timeline_project_filter_test.dart
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/timeline/timeline_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Snapshot snap(String id, String task, {String? projectId}) => Snapshot(
  id: id,
  userId: 'u',
  task: task,
  projectId: projectId,
  tags: '[]',
  links: '[]',
  status: 'active',
  createdAt: 1,
  updatedAt: 1,
  resumedAt: null,
  isSynced: false,
);

void main() {
  testWidgets('selecting a project filter hides other snapshots', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allSnapshotsProvider.overrideWith(
            (ref) => Stream.value([snap('a', 'InProj', projectId: 'p1'), snap('b', 'NoProj')]),
          ),
          projectFilterProvider.overrideWith(() {
            final n = ProjectFilterNotifier();
            return n;
          }),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TimelineScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Both visible with no filter.
    expect(find.text('InProj'), findsOneWidget);
    expect(find.text('NoProj'), findsOneWidget);
  });
}
```

> The implementer should extend this test to set the filter and assert `NoProj` disappears, using whatever filter control the timeline exposes. Keep the assertion that selecting `p1` leaves only `InProj`.

- [ ] **Step 2: Run test to verify it fails (or compiles against the new filter)**

Run: `flutter test test/features/timeline_project_filter_test.dart`
Expected: FAIL until the timeline reads `projectFilterProvider`.

- [ ] **Step 3: Apply the project filter in the timeline**

In `lib/features/timeline/timeline_screen.dart`, where the snapshot list is built from `allSnapshotsProvider`, read `projectFilterProvider` and filter:

```dart
    final projectId = ref.watch(projectFilterProvider);
    // ... where `list` is the loaded List<Snapshot>:
    final filtered = projectId == null
        ? list
        : [for (final s in list) if (s.projectId == projectId) s];
```

Add a project filter control (mirror the existing tag filter UI). Provide a `DropdownButton<String?>` of `projectsProvider` values with a "No project / All" entry that sets `projectFilterProvider`. (Reuse the existing tag-filter placement.)

- [ ] **Step 4: Show the project chip on the detail screen**

In `lib/features/snapshot/snapshot_detail_screen.dart`, in the `data:` builder, when `s.projectId != null`, render the project name + colour by reading `projectsProvider` and finding the matching project:

```dart
                if (s.projectId != null)
                  ref.watch(projectsProvider).maybeWhen(
                    data: (projects) {
                      final p = projects.where((p) => p.id == s.projectId).firstOrNull;
                      if (p == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Chip(
                          avatar: CircleAvatar(
                            backgroundColor: Color(
                              int.parse('FF${p.color.replaceFirst('#', '')}', radix: 16),
                            ),
                            radius: 7,
                          ),
                          label: Text(p.name),
                        ),
                      );
                    },
                    orElse: () => const SizedBox.shrink(),
                  ),
```

(`firstOrNull` is from `package:collection` if not already available — otherwise use a manual loop. Add the import only if needed.)

- [ ] **Step 5: Run the test + suite**

Run: `flutter test test/features/timeline_project_filter_test.dart`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: PASS; analyze clean; full suite green.

- [ ] **Step 6: Commit**

```bash
git add lib/features/snapshot/snapshot_detail_screen.dart lib/features/timeline/timeline_screen.dart test/features/timeline_project_filter_test.dart
git commit -m "feat: project chip on detail + timeline project filter"
```

---

### Task 13: Finish — full gate + PR

- [ ] **Step 1: Format + gate**

Run: `dart format .` then `dart format --output=none --set-exit-if-changed .`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: format clean; analyze clean; all tests pass.

- [ ] **Step 2: Commit any formatting**

```bash
git add -A && git commit -m "style: format projects code" || echo "nothing to format"
```

- [ ] **Step 3: Push + open PR to develop**

```bash
git push -u origin feature/3c-ii-projects
gh pr create --base develop --head feature/3c-ii-projects \
  --title "feat: Phase 3C-ii — projects (with sync)" \
  --body "Implements docs/superpowers/specs/2026-06-21-phase3c-ii-projects-design.md: local Projects table (schema v2), ProjectRepository, ProjectRemote + Supabase adapter, SyncEngine push-routing + project pull watermark, projects screen, picker, detail chip, and timeline filter. Remote migration 0002 must be applied to both Supabase projects (see the plan's USER-VERIFY note)."
```

- [ ] **Step 4: Confirm CI green**

Run: `gh pr checks --watch`
Expected: "Format, analyze & test" + "Android build" pass.

---

## Self-Review

**1. Spec coverage:**
- Local Projects table + migration v2 → Task 1. ✅
- DB methods incl. clearSnapshotsProject → Task 2. ✅
- ProjectRemote + fake + Supabase → Tasks 3, 4. ✅
- Remote migration updated_at → Task 5 (+ USER-VERIFY apply). ✅
- SyncEngine push-routing by table_name + project pull watermark + syncNow order → Task 6. ✅
- ProjectRepository (CRUD + delete-cascade enqueue) → Task 7. ✅
- Providers (remote/repo/list/filter) + wire sync → Task 8. ✅
- Strings → Task 9. ✅
- Projects screen + route + Settings → Task 10. ✅
- Assign project in form + create wiring → Task 11. ✅
- Detail chip + timeline filter → Task 12. ✅
- Delete behaviour (projectId null) → Task 2 + Task 7 (tested). ✅

**2. Placeholder scan:** No "TBD"/"implement later". Two tasks (11, 12) carry explicit implementer NOTES to verify a neighbouring signature (`SnapshotRepository.create` projectId param) and to extend a filter test — these are concrete instructions, not vague placeholders.

**3. Type consistency:** `Project`/`ProjectsCompanion` (Task 1) used in Tasks 2,6,7,8,10,11,12; `ProjectRemote`/`RemoteProject` (Task 3) used in 4,6,8; `ProjectRepository(db, {resolveUserId, now})` (Task 7) used in 8,10; `projectsProvider`/`projectFilterProvider`/`projectRepositoryProvider` (Task 8) used in 10,11,12; `clearSnapshotsProject(id, now)` (Task 2) used in Task 7; `SyncEngine(... projectRemote:)` (Task 6) used in Task 8 and updated in existing tests. Consistent.

**Known limitation (from spec):** projects created while logged out keep the device id (no login re-stamp) — documented, out of scope.
