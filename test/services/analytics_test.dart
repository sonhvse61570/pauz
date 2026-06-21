import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/services/analytics.dart';

void main() {
  test('event names match the spec (doc 13) exactly', () {
    expect(AnalyticsEvent.appOpened, 'app_opened');
    expect(AnalyticsEvent.snapshotCreated, 'snapshot_created');
    expect(AnalyticsEvent.snapshotResumed, 'snapshot_resumed');
    expect(AnalyticsEvent.reminderReceived, 'reminder_received');
    expect(AnalyticsEvent.reminderTapped, 'reminder_tapped');
    expect(AnalyticsEvent.widgetTapped, 'widget_tapped');
    expect(AnalyticsEvent.onboardingCompleted, 'onboarding_completed');
    expect(AnalyticsEvent.languageChanged, 'language_changed');
  });

  test('NoopAnalytics is a no-op and never throws', () {
    final a = NoopAnalytics();
    expect(() {
      a.track(AnalyticsEvent.appOpened);
      a.track(AnalyticsEvent.snapshotCreated, {'has_tag': true});
      a.setUser('user-1');
      a.reset();
    }, returnsNormally);
  });
}
