import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/widget/current_context.dart';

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
  group('currentActiveSnapshot', () {
    test('returns the active snapshot with the greatest createdAt', () {
      final list = [
        _snap(id: 'a', status: 'active', createdAt: 100),
        _snap(id: 'b', status: 'active', createdAt: 300),
        _snap(id: 'c', status: 'active', createdAt: 200),
      ];
      expect(currentActiveSnapshot(list)?.id, 'b');
    });

    test('ignores resumed snapshots even if newer', () {
      final list = [
        _snap(id: 'a', status: 'active', createdAt: 100),
        _snap(id: 'b', status: 'resumed', createdAt: 500),
      ];
      expect(currentActiveSnapshot(list)?.id, 'a');
    });

    test('returns null for an empty list', () {
      expect(currentActiveSnapshot([]), isNull);
    });

    test('returns null when there are no active snapshots', () {
      final list = [_snap(id: 'a', status: 'resumed', createdAt: 100)];
      expect(currentActiveSnapshot(list), isNull);
    });
  });

  group('widgetRouteForUri', () {
    test('maps pauz://snapshot/{id} to /snapshot/{id}', () {
      expect(
        widgetRouteForUri(Uri.parse('pauz://snapshot/abc-123')),
        '/snapshot/abc-123',
      );
    });

    test('returns null for an unrelated scheme', () {
      expect(
        widgetRouteForUri(Uri.parse('https://example.com/snapshot/x')),
        isNull,
      );
    });

    test('returns null for a pauz uri that is not a snapshot link', () {
      expect(widgetRouteForUri(Uri.parse('pauz://login-callback')), isNull);
    });

    test('returns null when the id is missing', () {
      expect(widgetRouteForUri(Uri.parse('pauz://snapshot/')), isNull);
    });
  });
}
