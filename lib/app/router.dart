import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_screen.dart';
import '../features/projects/projects_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/settings/delete_account_screen.dart';
import '../features/settings/language_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/theme_screen.dart';
import '../features/snapshot/snapshot_confirm_screen.dart';
import '../features/snapshot/snapshot_create_screen.dart';
import '../features/snapshot/snapshot_detail_screen.dart';
import '../features/snapshot/snapshot_edit_screen.dart';
import '../features/stats/stats_screen.dart';
import '../features/timeline/timeline_screen.dart';
import '../l10n/app_localizations.dart';

GoRouter buildRouter({bool Function()? isOnboardingDone}) {
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      if (isOnboardingDone == null) return null; // gate disabled (e.g. tests)
      final done = isOnboardingDone();
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!done && !atOnboarding) return '/onboarding';
      if (done && atOnboarding) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (c, s) => const OnboardingScreen()),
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
              GoRoute(path: '/stats', builder: (c, s) => const StatsScreen()),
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
      GoRoute(path: '/projects', builder: (c, s) => const ProjectsScreen()),
      GoRoute(path: '/language', builder: (c, s) => const LanguageScreen()),
      GoRoute(path: '/theme', builder: (c, s) => const ThemeScreen()),
      GoRoute(
        path: '/settings/delete',
        builder: (c, s) => const DeleteAccountScreen(),
      ),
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
        path: '/snapshot/:id/edit',
        builder: (c, s) => SnapshotEditScreen(id: s.pathParameters['id']!),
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
