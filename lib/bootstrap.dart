import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/env.dart';
import 'app/theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/providers.dart';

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
  runApp(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(env),
        settingsBoxProvider.overrideWithValue(settingsBox),
        supabaseClientProvider.overrideWithValue(Supabase.instance.client),
      ],
      child: const PauzApp(),
    ),
  );
}

class PauzApp extends ConsumerWidget {
  const PauzApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncControllerProvider); // eagerly start auth listener + triggers
    ref.watch(reminderControllerProvider); // eagerly start reminder scheduler
    ref.watch(widgetSyncControllerProvider); // eagerly start widget bridge
    final env = ref.watch(envProvider);
    final locale = ref.watch(localeProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: env.appName,
      debugShowCheckedModeBanner: env.showBanner,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}
