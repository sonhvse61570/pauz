import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/services/analytics.dart';

class RecordingAnalytics implements Analytics {
  final List<(String, Map<String, Object?>)> events = [];
  @override
  void track(String event, [Map<String, Object?> props = const {}]) =>
      events.add((event, props));
  @override
  void setUser(String? id) {}
  @override
  void reset() {}
}

void main() {
  test('snapshot_created prop contract: flags + counts, no content', () {
    final a = RecordingAnalytics();
    a.track(AnalyticsEvent.snapshotCreated, {
      'has_tag': true,
      'has_project': false,
      'link_count': 2,
    });
    final (name, props) = a.events.single;
    expect(name, 'snapshot_created');
    expect(props.keys, containsAll(['has_tag', 'has_project', 'link_count']));
    expect(props['link_count'], 2);
    // Privacy: the contract carries no snapshot text fields.
    expect(props.keys, isNot(contains('task')));
    expect(props.keys, isNot(contains('progress')));
    expect(props.keys, isNot(contains('next_step')));
  });

  test('snapshot_resumed is emitted without properties', () {
    final a = RecordingAnalytics();
    a.track(AnalyticsEvent.snapshotResumed);
    final (name, props) = a.events.single;
    expect(name, 'snapshot_resumed');
    expect(props, isEmpty);
  });
}
