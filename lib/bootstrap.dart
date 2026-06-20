import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/env.dart';

/// Shared entry used by every flavor. The full app widget is wired in Task 5.
Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      child: _BootstrapApp(env: env),
    ),
  );
}

/// Temporary root until the router + MaterialApp land in Task 5.
class _BootstrapApp extends StatelessWidget {
  const _BootstrapApp({required this.env});
  final Env env;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: env.appName,
      home: Scaffold(body: Center(child: Text(env.appName))),
    );
  }
}
