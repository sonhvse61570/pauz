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
