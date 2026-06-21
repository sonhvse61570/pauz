import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';

void main() {
  test('remoteWins only when strictly newer', () {
    expect(remoteWins(2, 1), isTrue);
    expect(remoteWins(1, 1), isFalse);
    expect(remoteWins(1, 2), isFalse);
  });

  test('fake remote fetchUpdatedSince filters by updatedAt', () async {
    final remote = FakeSnapshotRemote();
    await remote.upsert(
      const RemoteSnapshot(
        id: 'a',
        userId: 'u',
        task: 't',
        tags: [],
        linksJson: '[]',
        status: 'active',
        createdAt: 1,
        updatedAt: 5,
      ),
    );
    await remote.upsert(
      const RemoteSnapshot(
        id: 'b',
        userId: 'u',
        task: 't',
        tags: [],
        linksJson: '[]',
        status: 'active',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    final since = await remote.fetchUpdatedSince(3, 'u');
    expect(since.map((r) => r.id), ['a']);
  });
}
