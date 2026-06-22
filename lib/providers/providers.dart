import 'dart:async';
import 'dart:developer';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/env.dart';
import '../app/router.dart';
import '../data/local/database.dart';
import '../data/local/device_user.dart';
import '../data/remote/project_remote.dart';
import '../data/remote/device_token_remote.dart';
import '../data/remote/snapshot_remote.dart';
import '../data/remote/supabase_auth.dart';
import '../data/remote/supabase_project_remote.dart';
import '../data/remote/supabase_snapshot_remote.dart';
import '../data/repositories/project_repository.dart';
import '../data/repositories/snapshot_repository.dart';
import '../features/stats/period_stats.dart';
import '../l10n/app_localizations.dart';
import '../features/widget/current_context.dart';
import '../services/account_service.dart';
import '../services/ai_summary_service.dart';
import '../services/export_service.dart';
import '../services/analytics.dart';
import '../services/consent_service.dart';
import '../services/fln_reminder_notifier.dart';
import '../services/onboarding_service.dart';
import '../services/home_widget_gateway.dart';
import '../services/link_preview_service.dart';
import '../services/push_gateway.dart';
import '../services/push_token_service.dart';
import '../services/reminder_notifier.dart';
import '../services/reminder_service.dart';
import '../services/restamp_service.dart';
import '../services/sync_engine.dart';
import '../services/widget_gateway.dart';
import '../services/widget_sync_service.dart';

final envProvider = Provider<Env>(
  (ref) => throw UnimplementedError('override in bootstrap'),
);

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => throw UnimplementedError('override in bootstrap'),
);

final consentServiceProvider = Provider<ConsentService>(
  (ref) => ConsentService(ref.watch(settingsBoxProvider)),
);

/// PostHog only when a key is configured AND the user has opted in. Watching
/// consent means flipping it rebuilds this provider and every emit point picks
/// up the new instance automatically.
final analyticsProvider = Provider<Analytics>((ref) {
  final hasKey = ref.watch(envProvider).posthogApiKey.isNotEmpty;
  final consent = ref.watch(analyticsConsentProvider);
  return (hasKey && consent) ? PostHogAnalytics() : NoopAnalytics();
});

/// Reactive view of the analytics-consent flag for the onboarding slide and the
/// Settings switch. Toggling also starts/stops the PostHog SDK so nothing is
/// captured while consent is withdrawn.
class AnalyticsConsentNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(consentServiceProvider).isGranted();

  Future<void> set(bool value) async {
    await ref.read(consentServiceProvider).set(value);
    final hasKey = ref.read(envProvider).posthogApiKey.isNotEmpty;
    if (hasKey) {
      if (value) {
        await Posthog().enable();
      } else {
        await Posthog().disable();
        await Posthog().reset();
      }
    }
    state = value;
  }
}

final analyticsConsentProvider =
    NotifierProvider<AnalyticsConsentNotifier, bool>(
      AnalyticsConsentNotifier.new,
    );

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(openConnection());
  ref.onDispose(db.close);
  return db;
});

final settingsBoxProvider = Provider<Box<String>>((ref) {
  throw UnimplementedError('override in bootstrap once Hive is open');
});

final deviceUserProvider = Provider<DeviceUser>((ref) {
  return DeviceUser(ref.watch(settingsBoxProvider));
});

final onboardingServiceProvider = Provider<OnboardingService>(
  (ref) => OnboardingService(ref.watch(settingsBoxProvider)),
);

final snapshotRepositoryProvider = Provider<SnapshotRepository>((ref) {
  return SnapshotRepository(
    ref.watch(databaseProvider),
    resolveUserId: ref.watch(currentUserIdResolverProvider),
  );
});

final recentSnapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>((
  ref,
) {
  return ref.watch(snapshotRepositoryProvider).watchRecent();
});

final allSnapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>((ref) {
  return ref.watch(snapshotRepositoryProvider).watchAll();
});

final snapshotByIdProvider = StreamProvider.autoDispose
    .family<Snapshot?, String>((ref, id) {
      return ref.watch(snapshotRepositoryProvider).watchById(id);
    });

class TagFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setTag(String? tag) => state = tag;
}

final tagFilterProvider = NotifierProvider<TagFilterNotifier, String?>(
  TagFilterNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  static const _key = 'locale';
  @override
  Locale build() {
    final code = ref.watch(settingsBoxProvider).get(_key);
    return Locale(code ?? 'en');
  }

  void setLocale(String code) {
    ref.read(settingsBoxProvider).put(_key, code);
    state = Locale(code);
    ref.read(analyticsProvider).track(AnalyticsEvent.languageChanged, {
      'locale': code,
    });
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

/// Persists the user's theme choice in the shared `settings` box. Defaults to
/// [ThemeMode.system] (follow the OS) until the user picks Light or Dark.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';
  @override
  ThemeMode build() => _parse(ref.watch(settingsBoxProvider).get(_key));

  void setMode(ThemeMode mode) {
    ref.read(settingsBoxProvider).put(_key, mode.name);
    state = mode;
  }

  static ThemeMode _parse(String? value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

final routerProvider = Provider<GoRouter>((ref) {
  final onboarding = ref.watch(onboardingServiceProvider);
  return buildRouter(isOnboardingDone: onboarding.isDone);
});

final supabaseAuthProvider = Provider<SupabaseAuth>(
  (ref) => SupabaseAuth(ref.watch(supabaseClientProvider)),
);

final authStateProvider = StreamProvider<User?>((ref) {
  final auth = ref.watch(supabaseAuthProvider);
  return auth.authStateChanges().map((s) => s.session?.user);
});

/// Resolver used by the repository to stamp writes with the active identity.
final currentUserIdResolverProvider = Provider<Future<String> Function()>((
  ref,
) {
  final auth = ref.watch(supabaseAuthProvider);
  final deviceUser = ref.watch(deviceUserProvider);
  return () => resolveCurrentUserId(
    authUserId: auth.currentUserId,
    deviceUser: deviceUser,
  );
});

final snapshotRemoteProvider = Provider<SnapshotRemote>(
  (ref) => SupabaseSnapshotRemote(ref.watch(supabaseClientProvider)),
);

final projectRemoteProvider = Provider<ProjectRemote>(
  (ref) => SupabaseProjectRemote(ref.watch(supabaseClientProvider)),
);

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepository(
    ref.watch(databaseProvider),
    resolveUserId: ref.watch(currentUserIdResolverProvider),
  );
});

final projectsProvider = StreamProvider.autoDispose<List<Project>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll(),
);

class ProjectFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? id) => state = id;
}

final projectFilterProvider = NotifierProvider<ProjectFilterNotifier, String?>(
  ProjectFilterNotifier.new,
);

final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(
    db: ref.watch(databaseProvider),
    remote: ref.watch(snapshotRemoteProvider),
    projectRemote: ref.watch(projectRemoteProvider),
    settingsBox: ref.watch(settingsBoxProvider),
  );
});

final restampServiceProvider = Provider<RestampService>((ref) {
  return RestampService(
    db: ref.watch(databaseProvider),
    deviceUser: ref.watch(deviceUserProvider),
  );
});

/// Watches auth; on login re-stamps then syncs and wires connectivity/lifecycle
/// triggers. Eager — must be activated via [ref.watch] in bootstrap.
final syncControllerProvider = Provider<void>((ref) {
  ref.listen<AsyncValue<User?>>(authStateProvider, (prev, next) async {
    final user = next.value;
    if (user == null) return; // loading, error, or logged out: sync idle
    try {
      await ref.read(restampServiceProvider).restampIfNeeded(user.id);
      await ref.read(syncEngineProvider).syncNow(user.id);
    } catch (e) {
      log('sync failed', name: 'sync', error: e);
    }
  }, fireImmediately: true);

  // Connectivity trigger: re-sync when network returns.
  final connectivitySub = Connectivity().onConnectivityChanged.listen((
    results,
  ) async {
    final hasConnection = results.any((r) => r != ConnectivityResult.none);
    if (!hasConnection) return;
    final userId = ref.read(supabaseAuthProvider).currentUserId;
    if (userId == null) return;
    await ref.read(syncEngineProvider).syncNow(userId);
  });
  ref.onDispose(connectivitySub.cancel);

  // App-lifecycle trigger: re-sync on resume.
  final observer = _SyncLifecycleObserver(
    onResume: () async {
      ref.read(analyticsProvider).track(AnalyticsEvent.appOpened);
      final userId = ref.read(supabaseAuthProvider).currentUserId;
      if (userId == null) return;
      await ref.read(syncEngineProvider).syncNow(userId);
    },
  );
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
});

class _SyncLifecycleObserver extends WidgetsBindingObserver {
  _SyncLifecycleObserver({required this.onResume});
  final Future<void> Function() onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onResume();
    }
  }
}

final reminderNotifierProvider = Provider<ReminderNotifier>(
  (ref) => FlnReminderNotifier(FlutterLocalNotificationsPlugin()),
);

final reminderServiceProvider = Provider<ReminderService>((ref) {
  return ReminderService(
    notifier: ref.watch(reminderNotifierProvider),
    box: ref.watch(settingsBoxProvider),
  );
});

/// Reactive view of the reminders-enabled flag for the Settings switch.
class ReminderEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(reminderServiceProvider).isEnabled;

  Future<void> set(bool value) async {
    await ref.read(reminderServiceProvider).setEnabled(value);
    state = value;
  }
}

final reminderEnabledProvider = NotifierProvider<ReminderEnabledNotifier, bool>(
  ReminderEnabledNotifier.new,
);

/// Whether the OS currently permits notifications. Drives the Settings
/// "blocked" hint. autoDispose so it re-checks whenever Settings is reopened.
final reminderPermissionProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(reminderNotifierProvider).hasPermission(),
);

/// Eager — initializes notifications, routes taps, requests permission on first
/// launch when enabled, and schedules interrupt reminders on app pause.
/// Activate via [ref.watch] in bootstrap (like [syncControllerProvider]).
final reminderControllerProvider = Provider<void>((ref) {
  final notifier = ref.watch(reminderNotifierProvider);
  final service = ref.watch(reminderServiceProvider);

  if (notifier is FlnReminderNotifier) {
    notifier.onTap = (actionId, payload) {
      ref.read(analyticsProvider).track(AnalyticsEvent.reminderTapped);
      final target = actionId == 'capture' ? '/snapshot/create' : payload;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(routerProvider).go(target),
      );
    };
    unawaited(notifier.init());
  }
  if (service.isEnabled) {
    Future.microtask(notifier.requestPermission);
  }

  final observer = _ReminderLifecycleObserver(
    onPaused: (activeForeground) async {
      final l = await AppLocalizations.delegate.load(ref.read(localeProvider));
      final list = ref.read(allSnapshotsProvider).value ?? const <Snapshot>[];
      final active = currentActiveSnapshot(list);
      final scheduled = await service.onAppPaused(
        activeForeground: activeForeground,
        title: l.reminderTitle,
        body: l.reminderBody,
        activeSnapshotId: active?.id,
        resumeActionTitle: l.reminderResume,
        captureActionTitle: l.reminderCapture,
      );
      if (scheduled) {
        ref.read(analyticsProvider).track(AnalyticsEvent.reminderReceived);
      }
    },
  );
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
});

class _ReminderLifecycleObserver extends WidgetsBindingObserver {
  _ReminderLifecycleObserver({required this.onPaused});
  final Future<void> Function(Duration activeForeground) onPaused;
  DateTime _resumedAt = DateTime.now();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resumedAt = DateTime.now();
    } else if (state == AppLifecycleState.paused) {
      onPaused(DateTime.now().difference(_resumedAt));
    }
  }
}

final widgetGatewayProvider = Provider<WidgetGateway>(
  (ref) => HomeWidgetGateway(ref.watch(envProvider).appGroupId),
);

/// Fetches a page `<title>` to prefill a link's label. Overridden with a fake
/// in widget tests so the form never hits the network.
final linkPreviewServiceProvider = Provider<LinkPreviewService>(
  (ref) => HttpLinkPreviewService(),
);

final pushGatewayProvider = Provider<PushGateway>(
  (ref) => FirebaseMessagingPushGateway(FirebaseMessaging.instance),
);

final deviceTokenRemoteProvider = Provider<DeviceTokenRemote>(
  (ref) => SupabaseDeviceTokenRemote(ref.watch(supabaseClientProvider)),
);

final pushTokenServiceProvider = Provider<PushTokenService>((ref) {
  return PushTokenService(
    gateway: ref.watch(pushGatewayProvider),
    remote: ref.watch(deviceTokenRemoteProvider),
    platform: Platform.isIOS ? 'ios' : 'android',
  );
});

/// Eager — registers the FCM token on login, removes it on logout, refreshes it
/// on rotation, and routes push taps to the snapshot. Resilient: if Firebase is
/// unavailable the push paths are simply skipped. Activate via [ref.watch] in
/// bootstrap (like [reminderControllerProvider]).
final pushControllerProvider = Provider<void>((ref) {
  final service = ref.watch(pushTokenServiceProvider);

  ref.listen<AsyncValue<User?>>(authStateProvider, (prev, next) async {
    final user = next.value;
    try {
      if (user == null) {
        await service.unregister();
      } else {
        await service.register(user.id);
      }
    } catch (e) {
      log('push register failed', name: 'push', error: e);
    }
  }, fireImmediately: true);

  void go(String route) => WidgetsBinding.instance.addPostFrameCallback(
    (_) => ref.read(routerProvider).go(route),
  );

  try {
    final gateway = ref.watch(pushGatewayProvider);
    final refreshSub = gateway.onTokenRefresh.listen((token) async {
      final userId = ref.read(supabaseAuthProvider).currentUserId;
      if (userId == null) return;
      try {
        await service.onTokenRefresh(userId, token);
      } catch (e) {
        log('push token refresh failed', name: 'push', error: e);
      }
    });
    ref.onDispose(refreshSub.cancel);

    final routeSub = gateway.onNotificationRoute.listen(go);
    ref.onDispose(routeSub.cancel);

    gateway.initialNotificationRoute().then((route) {
      if (route != null) go(route);
    });
  } catch (e) {
    log('push routing unavailable', name: 'push', error: e);
  }
});

/// Eager — initializes the widget bridge, routes widget taps, and pushes the
/// current active snapshot to the widget whenever the snapshot stream changes.
/// Activate via [ref.watch] in bootstrap (like [reminderControllerProvider]).
final widgetSyncControllerProvider = Provider<void>((ref) {
  final gateway = ref.watch(widgetGatewayProvider);
  final service = WidgetSyncService(gateway);

  if (gateway is HomeWidgetGateway) {
    gateway.onClick = (uri) {
      final route = widgetRouteForUri(uri);
      if (route == null) return;
      ref.read(analyticsProvider).track(AnalyticsEvent.widgetTapped);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(routerProvider).go(route),
      );
    };
  }
  unawaited(gateway.init());

  ref.listen<AsyncValue<List<Snapshot>>>(allSnapshotsProvider, (prev, next) {
    final list = next.value;
    if (list == null) return;
    unawaited(service.sync(list));
  }, fireImmediately: true);
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String value) => state = value;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

class StatsPeriodNotifier extends Notifier<StatsPeriod> {
  @override
  StatsPeriod build() => StatsPeriod.today;
  void set(StatsPeriod period) => state = period;
}

final statsPeriodProvider = NotifierProvider<StatsPeriodNotifier, StatsPeriod>(
  StatsPeriodNotifier.new,
);

/// Calls the `ai-summary` edge function, caching one result per (day, locale).
final aiSummaryServiceProvider = Provider<AiSummaryService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AiSummaryService(
    cache: ref.watch(settingsBoxProvider),
    invoke: (date, locale) async {
      final res = await client.functions.invoke(
        'ai-summary',
        body: {'date': date, 'locale': locale},
      );
      final data = res.data;
      return data is Map ? data.cast<String, dynamic>() : <String, dynamic>{};
    },
  );
});

/// Today's AI summary for the active locale. autoDispose so it re-fetches when
/// the Stats tab is reopened (and respects the per-day client cache).
final todaySummaryProvider = FutureProvider.autoDispose<AiSummary>((ref) {
  final locale = ref.watch(localeProvider).languageCode;
  return ref.watch(aiSummaryServiceProvider).forDay(DateTime.now(), locale);
});

/// Recomputes whenever the snapshot stream or the selected period changes.
/// While the stream is loading it computes over an empty list (-> empty stats).
final statsProvider = Provider.autoDispose<PeriodStats>((ref) {
  final all = ref.watch(allSnapshotsProvider).value ?? const <Snapshot>[];
  final period = ref.watch(statsPeriodProvider);
  return PeriodStats.compute(filterByPeriod(all, period, DateTime.now()));
});

/// Injectable URL launcher so detail-screen taps are testable without the
/// platform channel. Returns whether the launch succeeded.
final launchUrlProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(ref.watch(databaseProvider)),
);

final accountServiceProvider = Provider<AccountService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AccountService(
    deleteRemote: () async {
      final res = await client.functions.invoke('delete-account');
      if (res.status != 200) {
        throw Exception('delete-account failed (${res.status})');
      }
    },
    db: ref.watch(databaseProvider),
    settingsBox: ref.watch(settingsBoxProvider),
    analytics: ref.watch(analyticsProvider),
    signOut: () => ref.read(supabaseAuthProvider).signOut(),
  );
});
