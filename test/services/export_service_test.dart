// test/services/export_service_test.dart
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/services/export_service.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('buildExport has the expected shape and content', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'a',
        userId: 'u1',
        task: 'Write spec',
        progress: const Value('half'),
        createdAt: 1000,
        updatedAt: 1000,
      ),
    );
    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1',
        userId: 'u1',
        name: 'Pauz',
        createdAt: 1,
        updatedAt: 1,
      ),
    );

    final map = await ExportService(
      db,
    ).buildExport(now: DateTime.utc(2026, 6, 22));

    expect(map['app'], 'pauz');
    expect(map['exportedAt'], '2026-06-22T00:00:00.000Z');
    final snaps = map['snapshots'] as List;
    final projs = map['projects'] as List;
    expect(snaps, hasLength(1));
    expect((snaps.first as Map)['task'], 'Write spec');
    expect((snaps.first as Map)['progress'], 'half');
    expect(projs, hasLength(1));
    expect((projs.first as Map)['name'], 'Pauz');
  });

  test('empty DB produces empty arrays, not an error', () async {
    final map = await ExportService(
      db,
    ).buildExport(now: DateTime.utc(2026, 6, 22));
    expect(map['snapshots'], isEmpty);
    expect(map['projects'], isEmpty);
  });
}
