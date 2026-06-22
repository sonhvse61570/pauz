import 'package:posthog_flutter/posthog_flutter.dart';

/// Canonical analytics event names. Single source of truth so emit points and
/// tests agree. Mirrors docs/core/13-analytics-monitoring.md.
class AnalyticsEvent {
  AnalyticsEvent._();

  static const String appOpened = 'app_opened';
  static const String snapshotCreated = 'snapshot_created';
  static const String snapshotEdited = 'snapshot_edited';
  static const String snapshotResumed = 'snapshot_resumed';
  static const String reminderReceived = 'reminder_received';
  static const String reminderTapped = 'reminder_tapped';
  static const String widgetTapped = 'widget_tapped';
  static const String onboardingCompleted = 'onboarding_completed';
  static const String languageChanged = 'language_changed';
}

/// Behavioural product analytics. Implementations MUST NOT receive or forward
/// snapshot content — only non-identifying counts/flags.
abstract class Analytics {
  void track(String event, [Map<String, Object?> props = const {}]);
  void setUser(String? id);
  void reset();
}

/// Used when no PostHog key is configured. All methods do nothing.
class NoopAnalytics implements Analytics {
  @override
  void track(String event, [Map<String, Object?> props = const {}]) {}

  @override
  void setUser(String? id) {}

  @override
  void reset() {}
}

/// Thin wrapper over the `posthog_flutter` singleton.
class PostHogAnalytics implements Analytics {
  PostHogAnalytics([Posthog? client]) : _posthog = client ?? Posthog();

  final Posthog _posthog;

  @override
  void track(String event, [Map<String, Object?> props = const {}]) {
    // PostHog's `capture` requires non-null property values; drop any nulls.
    final clean = <String, Object>{
      for (final e in props.entries)
        if (e.value != null) e.key: e.value!,
    };
    _posthog.capture(
      eventName: event,
      properties: clean.isEmpty ? null : clean,
    );
  }

  @override
  void setUser(String? id) {
    if (id == null) return;
    _posthog.identify(userId: id);
  }

  @override
  void reset() {
    _posthog.reset();
  }
}
