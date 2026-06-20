import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/env.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'l10n/app_localizations.dart';

Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ProviderScope(child: PauzApp(env: env)));
}

class PauzApp extends StatelessWidget {
  const PauzApp({super.key, required this.env});
  final Env env;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: env.appName,
      debugShowCheckedModeBanner: env.showBanner,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: buildRouter(),
    );
  }
}
