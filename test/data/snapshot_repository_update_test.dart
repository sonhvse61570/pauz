import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/converters.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/repositories/snapshot_repository.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    Hive.init('./.dart_tool/hive_repo_update_test');
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await db.close();
    await Hive.deleteFromDisk();
  });

  SnapshotRepository repo(int now) =>
      SnapshotRepository(db, resolveUserId: () async => 'u', now: () => now);

  test(
    'update changes fields, bumps updatedAt, enqueues an update op',
    () async {
      final id = await repo(1000).create(task: 'old');
      await repo(2000).update(
        id: id,
        task: 'new',
        progress: 'p',
        nextStep: 'n',
        links: const [SnapshotLink(label: 'PR', url: 'https://x')],
      );
      final row = await db.getSnapshotById(id);
      expect(row!.task, 'new');
      expect(row.progress, 'p');
      expect(row.nextStep, 'n');
      expect(row.updatedAt, 2000);
      expect(decodeLinks(row.links).single.url, 'https://x');

      final ops = await db.select(db.syncQueue).get();
      expect(
        ops.where((o) => o.operation == 'update' && o.rowId == id),
        isNotEmpty,
      );
    },
  );

  test('update on a missing row is a no-op', () async {
    await repo(1000).update(
      id: 'nope',
      task: 'x',
      progress: null,
      nextStep: null,
      links: const [],
    );
    expect(await db.getSnapshotById('nope'), isNull);
  });
}
