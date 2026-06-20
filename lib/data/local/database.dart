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

@DriftDatabase(tables: [Snapshots, SyncQueue])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  Stream<List<Snapshot>> watchRecentSnapshots({int limit = 20}) {
    return (select(snapshots)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .watch();
  }

  Stream<List<Snapshot>> watchAllSnapshots() {
    return (select(snapshots)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Stream<Snapshot?> watchSnapshotById(String id) {
    return (select(snapshots)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<Snapshot?> getSnapshotById(String id) {
    return (select(snapshots)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> insertSnapshot(SnapshotsCompanion c) =>
      into(snapshots).insert(c);

  Future<void> updateSnapshotRow(SnapshotsCompanion c) =>
      update(snapshots).replace(c);

  Future<int> enqueue(SyncQueueCompanion c) => into(syncQueue).insert(c);
}

LazyDatabase openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'pauz.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
