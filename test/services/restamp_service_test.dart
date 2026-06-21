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
    await box.clear();
  });

  test(
    'restamps device rows to auth id once, enqueues pushes, idempotent',
    () async {
      final deviceId = await device.getOrCreateId();
      await db.insertSnapshot(
        SnapshotsCompanion.insert(
          id: 's',
          userId: deviceId,
          task: 't',
          createdAt: 1,
          updatedAt: 1,
          isSynced: const Value(true),
        ),
      );
      final svc = RestampService(db: db, deviceUser: device, now: () => 9000);

      final n1 = await svc.restampIfNeeded('auth-1');
      expect(n1, 1);
      expect((await db.getSnapshotById('s'))!.userId, 'auth-1');
      expect(await db.getPendingSyncOps(), hasLength(1)); // queued for push

      final n2 = await svc.restampIfNeeded('auth-1');
      expect(n2, 0); // idempotent: no device rows remain
    },
  );

  test(
    're-stamp runs again after sign-out→write→re-login (regression: no permanent flag)',
    () async {
      final deviceId = await device.getOrCreateId();

      // First login: one device snapshot gets re-stamped.
      await db.insertSnapshot(
        SnapshotsCompanion.insert(
          id: 's1',
          userId: deviceId,
          task: 't',
          createdAt: 1,
          updatedAt: 1,
          isSynced: const Value(true),
        ),
      );
      final svc = RestampService(db: db, deviceUser: device, now: () => 9000);
      expect(await svc.restampIfNeeded('auth-1'), 1);

      // User signs out, creates a new snapshot offline (stamped with device id).
      await db.insertSnapshot(
        SnapshotsCompanion.insert(
          id: 's2',
          userId: deviceId,
          task: 't2',
          createdAt: 2,
          updatedAt: 2,
          isSynced: const Value(false),
        ),
      );

      // Re-login: the new device-owned row must be re-stamped.
      final n = await svc.restampIfNeeded('auth-1');
      expect(n, 1);
      expect((await db.getSnapshotById('s2'))!.userId, 'auth-1');
      // A push op was enqueued for s2.
      final ops = await db.getPendingSyncOps();
      expect(ops.where((op) => op.rowId == 's2'), hasLength(1));
    },
  );
}
