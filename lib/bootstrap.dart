import 'dart:developer';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/env.dart';
import 'app/theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/providers.dart';
import 'shared/widgets/flavor_banner.dart';

Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final settingsBox = await Hive.openBox<String>('settings');
  await Supabase.initialize(
    url: env.supabaseUrl,
    publishableKey: env.supabaseAnonKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
  );

  // Firebase backs push notifications. Optional: if native config is missing
  // (e.g. a build without google-services.json), push is simply disabled.
  try {
    await Firebase.initializeApp();
  } catch (e) {
    log('Firebase init skipped', name: 'push', error: e);
  }

  if (env.posthogApiKey.isNotEmpty) {
    final config = PostHogConfig(env.posthogApiKey)
      ..host = env.posthogHost
      ..captureApplicationLifecycleEvents =
          false; // we emit app_opened ourselves
    await Posthog().setup(config);
    // GDPR: nothing is captured until the user opts in (default false).
    if (settingsBox.get('analytics_consent') != 'true') {
      await Posthog().disable();
    }
  }

  Widget app() => ProviderScope(
    overrides: [
      envProvider.overrideWithValue(env),
      settingsBoxProvider.overrideWithValue(settingsBox),
      supabaseClientProvider.overrideWithValue(Supabase.instance.client),
    ],
    child: const PauzApp(),
  );

  if (env.sentryDsn.isEmpty) {
    runApp(app());
    return;
  }

  await SentryFlutter.init((options) {
    options.dsn = env.sentryDsn;
    options.environment = env.flavor.name;
    options.tracesSampleRate = env.isProd ? 0.2 : 1.0;
  }, appRunner: () => runApp(app()));
}

class PauzApp extends ConsumerWidget {
  const PauzApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncControllerProvider); // eagerly start auth listener + triggers
    ref.watch(reminderControllerProvider); // eagerly start reminder scheduler
    ref.watch(widgetSyncControllerProvider); // eagerly start widget bridge
    ref.watch(pushControllerProvider); // eagerly start FCM token + routing
    final env = ref.watch(envProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);
    if (env.sentryDsn.isNotEmpty) {
      // Keep crash reports tagged with the active language (updates on change).
      Sentry.configureScope((s) => s.setTag('locale', locale.languageCode));
    }
    return MaterialApp.router(
      title: env.appName,
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) =>
          FlavorBanner(env: env, child: child ?? const SizedBox.shrink()),
    );
  }
}
