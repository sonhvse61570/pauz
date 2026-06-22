import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/timeline/snapshot_search.dart';

Snapshot _s({
  required String id,
  required String task,
  String? progress,
  String? nextStep,
}) => Snapshot(
  id: id,
  userId: 'u',
  task: task,
  progress: progress,
  nextStep: nextStep,
  tags: '[]',
  links: '[]',
  projectId: null,
  status: 'active',
  createdAt: 0,
  updatedAt: 0,
  resumedAt: null,
  isSynced: false,
);

void main() {
  final items = [
    _s(id: '1', task: 'Refactor SyncEngine'),
    _s(id: '2', task: 'Write docs', progress: 'drafting the API guide'),
    _s(id: '3', task: 'Fix bug', nextStep: 'add a regression test'),
  ];

  test('empty/blank query returns all', () {
    expect(searchSnapshots(items, '').length, 3);
    expect(searchSnapshots(items, '   ').length, 3);
  });
  test('matches task case-insensitively', () {
    expect(searchSnapshots(items, 'sync').map((s) => s.id), ['1']);
  });
  test('matches progress and nextStep', () {
    expect(searchSnapshots(items, 'API').map((s) => s.id), ['2']);
    expect(searchSnapshots(items, 'regression').map((s) => s.id), ['3']);
  });
  test('no match returns empty', () {
    expect(searchSnapshots(items, 'zzz'), isEmpty);
  });
}
