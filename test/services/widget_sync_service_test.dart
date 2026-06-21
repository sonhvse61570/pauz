import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/services/widget_gateway.dart';
import 'package:pauz/services/widget_sync_service.dart';

Snapshot _snap({
  required String id,
  required String status,
  required int createdAt,
}) {
  return Snapshot(
    id: id,
    userId: 'u',
    task: 'task-$id',
    nextStep: 'next-$id',
    tags: '[]',
    links: '[]',
    status: status,
    createdAt: createdAt,
    updatedAt: createdAt,
    isSynced: false,
  );
}

void main() {
  late FakeWidgetGateway gateway;
  late WidgetSyncService service;

  setUp(() {
    gateway = FakeWidgetGateway();
    service = WidgetSyncService(gateway);
  });

  test('pushes the current active snapshot', () async {
    await service.sync([_snap(id: 'a', status: 'active', createdAt: 100)]);
    expect(gateway.dataCalls, hasLength(1));
    expect(gateway.dataCalls.single?.id, 'a');
  });

  test('pushes null when there is no active snapshot', () async {
    await service.sync([_snap(id: 'a', status: 'resumed', createdAt: 100)]);
    expect(gateway.dataCalls, hasLength(1));
    expect(gateway.dataCalls.single, isNull);
  });

  test('does not re-push when the active id is unchanged', () async {
    final list = [_snap(id: 'a', status: 'active', createdAt: 100)];
    await service.sync(list);
    await service.sync(list);
    expect(gateway.dataCalls, hasLength(1));
  });

  test('pushes again when the active snapshot changes', () async {
    await service.sync([_snap(id: 'a', status: 'active', createdAt: 100)]);
    await service.sync([
      _snap(id: 'a', status: 'active', createdAt: 100),
      _snap(id: 'b', status: 'active', createdAt: 200),
    ]);
    expect(gateway.dataCalls.map((s) => s?.id).toList(), ['a', 'b']);
  });

  test(
    'pushes null once when active becomes empty, then stays quiet',
    () async {
      await service.sync([_snap(id: 'a', status: 'active', createdAt: 100)]);
      await service.sync([_snap(id: 'a', status: 'resumed', createdAt: 100)]);
      await service.sync(const []);
      expect(gateway.dataCalls.map((s) => s?.id).toList(), ['a', null]);
    },
  );
}
