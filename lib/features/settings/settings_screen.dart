import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final user = ref.watch(authStateProvider).value;
    final remindersOn = ref.watch(reminderEnabledProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.navSettings)),
      body: ListView(
        children: [
          SwitchListTile(
            key: const Key('settings_reminders'),
            secondary: const Icon(Icons.notifications_active_outlined),
            title: Text(t.settingsReminders),
            subtitle: Text(t.settingsRemindersSubtitle),
            value: remindersOn,
            onChanged: (v) => ref.read(reminderEnabledProvider.notifier).set(v),
          ),
          const Divider(height: 0),
          if (user == null)
            ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(t.settingsSignInToSync),
              subtitle: Text(t.settingsSyncOff),
              onTap: () => context.go('/auth'),
            )
          else ...[
            ListTile(
              leading: const Icon(Icons.cloud_done_outlined),
              title: Text(
                t.settingsSignedInAs(
                  user.userMetadata?['full_name'] as String? ??
                      user.email ??
                      user.id,
                ),
              ),
              subtitle: Text(t.settingsSyncOn),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(t.settingsSignOut),
              onTap: () => ref.read(supabaseAuthProvider).signOut(),
            ),
          ],
        ],
      ),
    );
  }
}
