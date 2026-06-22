import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

class Snapshots extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get projectId => text().nullable()();
  TextColumn get task => text()();
  TextColumn get progress => text().nullable()();
  TextColumn get nextStep => text().nullable()();
  TextColumn get tags => text().withDefault(const Constant('[]'))();
  TextColumn get links => text().withDefault(const Constant('[]'))();
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get resumedAt => integer().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get operation => text()();
  TextColumn get syncTableName => text().named('table_name')();
  TextColumn get rowId => text()();
  TextColumn get payload => text()();
  IntColumn get createdAt => integer()();
}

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

@DriftDatabase(tables: [Snapshots, SyncQueue, Projects])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(projects);
    },
  );

  Stream<List<Snapshot>> watchRecentSnapshots({int limit = 20}) {
    return (select(snapshots)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .watch();
  }

  Stream<List<Snapshot>> watchAllSnapshots() {
    return (select(
      snapshots,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  }

  Stream<Snapshot?> watchSnapshotById(String id) {
    return (select(
      snapshots,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<Snapshot?> getSnapshotById(String id) {
    return (select(snapshots)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> insertSnapshot(SnapshotsCompanion c) =>
      into(snapshots).insert(c);

  Future<void> updateSnapshotRow(SnapshotsCompanion c) =>
      update(snapshots).replace(c);

  Future<int> enqueue(SyncQueueCompanion c) => into(syncQueue).insert(c);

  Future<List<SyncQueueData>> getPendingSyncOps() {
    return (select(syncQueue)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  Future<void> deleteSyncOp(int id) =>
      (delete(syncQueue)..where((t) => t.id.equals(id))).go();

  Future<void> markSnapshotSynced(String id) {
    return (update(snapshots)..where((t) => t.id.equals(id))).write(
      const SnapshotsCompanion(isSynced: Value(true)),
    );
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

  Future<List<String>> getPendingRestampRows(String oldUserId) async {
    final rows = await (select(
      snapshots,
    )..where((t) => t.userId.equals(oldUserId))).get();
    return rows.map((r) => r.id).toList();
  }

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
      (update(projects)..where((t) => t.id.equals(id))).write(
        const ProjectsCompanion(isSynced: Value(true)),
      );

  Future<List<Snapshot>> getAllSnapshots() {
    return (select(
      snapshots,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();
  }

  Future<List<Project>> getAllProjects() {
    return (select(projects)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
  }

  /// Removes every locally-stored row. Used after server-side account deletion.
  Future<void> wipe() => transaction(() async {
    await delete(snapshots).go();
    await delete(syncQueue).go();
    await delete(projects).go();
  });

  /// Nulls [projectId] on its snapshots (bump updatedAt, mark unsynced) and
  /// returns the affected snapshot ids so the caller can enqueue their sync.
  Future<List<String>> clearSnapshotsProject(String projectId, int now) async {
    final rows = await (select(
      snapshots,
    )..where((t) => t.projectId.equals(projectId))).get();
    await (update(
      snapshots,
    )..where((t) => t.projectId.equals(projectId))).write(
      SnapshotsCompanion(
        projectId: const Value(null),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
    return rows.map((r) => r.id).toList();
  }
}

LazyDatabase openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'pauz.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
