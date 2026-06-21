import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_screen.dart';
import '../features/home/home_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/snapshot/snapshot_confirm_screen.dart';
import '../features/snapshot/snapshot_create_screen.dart';
import '../features/snapshot/snapshot_detail_screen.dart';
import '../features/timeline/timeline_screen.dart';
import '../l10n/app_localizations.dart';

GoRouter buildRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navShell) =>
            _ScaffoldWithNav(shell: navShell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (c, s) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/timeline',
                builder: (c, s) => const TimelineScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stats',
                builder: (c, s) => const _ComingSoonScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (c, s) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/auth', builder: (c, s) => const AuthScreen()),
      GoRoute(
        path: '/snapshot/create',
        builder: (c, s) => const SnapshotCreateScreen(),
      ),
      GoRoute(
        path: '/snapshot/confirm',
        builder: (c, s) =>
            SnapshotConfirmScreen(id: s.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/snapshot/:id',
        builder: (c, s) => SnapshotDetailScreen(id: s.pathParameters['id']!),
      ),
    ],
  );
}

class _ScaffoldWithNav extends StatelessWidget {
  const _ScaffoldWithNav({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: t.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.view_agenda_outlined),
            label: t.navTimeline,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            label: t.navStats,
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            label: t.navSettings,
          ),
        ],
      ),
    );
  }
}

class _ComingSoonScreen extends StatelessWidget {
  const _ComingSoonScreen();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text(AppLocalizations.of(context).comingSoon)),
    );
  }
}
