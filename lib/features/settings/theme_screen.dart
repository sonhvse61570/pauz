import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

/// Lets the user pick the app theme: follow the system, or force light/dark.
class ThemeScreen extends ConsumerWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final current = ref.watch(themeModeProvider);

    final options = <(ThemeMode, String)>[
      (ThemeMode.system, t.themeSystem),
      (ThemeMode.light, t.themeLight),
      (ThemeMode.dark, t.themeDark),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(t.themeTitle)),
      body: ListView(
        children: [
          for (final (mode, label) in options)
            ListTile(
              key: Key('theme_${mode.name}'),
              title: Text(label),
              trailing: mode == current
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () => ref.read(themeModeProvider.notifier).setMode(mode),
            ),
        ],
      ),
    );
  }
}
