// test/services/account_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/services/account_service.dart';
import 'package:pauz/services/analytics.dart';
import 'package:drift/native.dart';

class _RecordingAnalytics implements Analytics {
  int resets = 0;
  @override
  void reset() => resets++;
  @override
  void setUser(String? id) {}
  @override
  void track(String event, [Map<String, Object?> props = const {}]) {}
}

void main() {
  late AppDatabase db;
  late Box<String> box;
  late _RecordingAnalytics analytics;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    Hive.init('./.dart_tool/hive_account_test');
    box = await Hive.openBox<String>('account_settings');
    await box.clear();
    await box.put('onboarding_done', 'true');
    analytics = _RecordingAnalytics();
  });
  tearDown(() async {
    await db.close();
    await box.clear();
  });

  test('successful delete wipes local state in order', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'a',
        userId: 'u1',
        task: 't',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    var signedOut = false;
    final service = AccountService(
      deleteRemote: () async {}, // success
      db: db,
      settingsBox: box,
      analytics: analytics,
      signOut: () async => signedOut = true,
    );

    await service.deleteAccount();

    expect(await db.getAllSnapshots(), isEmpty);
    expect(box.isEmpty, isTrue);
    expect(analytics.resets, 1);
    expect(signedOut, isTrue);
  });

  test('failed remote delete leaves local data intact', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'a',
        userId: 'u1',
        task: 't',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    var signedOut = false;
    final service = AccountService(
      deleteRemote: () async => throw Exception('server 500'),
      db: db,
      settingsBox: box,
      analytics: analytics,
      signOut: () async => signedOut = true,
    );

    await expectLater(service.deleteAccount(), throwsException);
    expect(await db.getAllSnapshots(), isNotEmpty); // untouched
    expect(box.isNotEmpty, isTrue);
    expect(signedOut, isFalse);
  });
}
