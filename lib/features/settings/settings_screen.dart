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
    // Show the OS-blocked hint only when reminders are on but permission was
    // denied (value resolved to false; null while loading is treated as ok).
    final remindersBlocked =
        remindersOn && ref.watch(reminderPermissionProvider).value == false;
    return Scaffold(
      appBar: AppBar(title: Text(t.navSettings)),
      body: ListView(
        children: [
          SwitchListTile(
            key: const Key('settings_reminders'),
            secondary: const Icon(Icons.notifications_active_outlined),
            title: Text(t.settingsReminders),
            subtitle: Text(
              remindersBlocked
                  ? t.settingsRemindersBlocked
                  : t.settingsRemindersSubtitle,
            ),
            value: remindersOn,
            onChanged: (v) async {
              await ref.read(reminderEnabledProvider.notifier).set(v);
              // Re-check OS permission after enabling triggers the prompt.
              ref.invalidate(reminderPermissionProvider);
            },
          ),
          const Divider(height: 0),
          ListTile(
            key: const Key('settings_language'),
            leading: const Icon(Icons.language_outlined),
            title: Text(t.settingsLanguage),
            onTap: () => context.push('/language'),
          ),
          const Divider(height: 0),
          ListTile(
            key: const Key('settings_theme'),
            leading: const Icon(Icons.brightness_6_outlined),
            title: Text(t.settingsTheme),
            onTap: () => context.push('/theme'),
          ),
          const Divider(height: 0),
          SwitchListTile(
            key: const Key('settings_analytics'),
            secondary: const Icon(Icons.insights_outlined),
            title: Text(t.settingsAnalytics),
            subtitle: Text(t.settingsAnalyticsSubtitle),
            value: ref.watch(analyticsConsentProvider),
            onChanged: (v) =>
                ref.read(analyticsConsentProvider.notifier).set(v),
          ),
          const Divider(height: 0),
          ListTile(
            key: const Key('settings_export'),
            leading: const Icon(Icons.download_outlined),
            title: Text(t.settingsExportData),
            onTap: () async {
              try {
                await ref.read(exportServiceProvider).exportToShareSheet();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(t.exportError)));
                }
              }
            },
          ),
          const Divider(height: 0),
          if (user == null)
            ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(t.settingsSignInToSync),
              subtitle: Text(t.settingsSyncOff),
              onTap: () => context.push('/auth'),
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
            const Divider(height: 0),
            ListTile(
              key: const Key('settings_delete_account'),
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                t.settingsDeleteAccount,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () => context.push('/settings/delete'),
            ),
          ],
        ],
      ),
    );
  }
}
