import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(authStateProvider).value;
    final remindersOn = ref.watch(reminderEnabledProvider);
    final remindersBlocked =
        remindersOn && ref.watch(reminderPermissionProvider).value == false;

    return Scaffold(
      appBar: AppBar(title: Text(t.navSettings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _Section(
            label: t.settingsSectionPreferences,
            isDark: isDark,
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
                  ref.invalidate(reminderPermissionProvider);
                },
              ),
              const _ItemDivider(),
              ListTile(
                key: const Key('settings_language'),
                leading: const Icon(Icons.language_outlined),
                title: Text(t.settingsLanguage),
                trailing: const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                onTap: () => context.push('/language'),
              ),
              const _ItemDivider(),
              ListTile(
                key: const Key('settings_theme'),
                leading: const Icon(Icons.brightness_6_outlined),
                title: Text(t.settingsTheme),
                trailing: const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                onTap: () => context.push('/theme'),
              ),
              const _ItemDivider(),
              SwitchListTile(
                key: const Key('settings_analytics'),
                secondary: const Icon(Icons.insights_outlined),
                title: Text(t.settingsAnalytics),
                subtitle: Text(t.settingsAnalyticsSubtitle),
                value: ref.watch(analyticsConsentProvider),
                onChanged: (v) =>
                    ref.read(analyticsConsentProvider.notifier).set(v),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _Section(
            label: t.settingsSectionData,
            isDark: isDark,
            children: [
              ListTile(
                key: const Key('settings_export'),
                leading: const Icon(Icons.download_outlined),
                title: Text(t.settingsExportData),
                trailing: const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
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
            ],
          ),
          const SizedBox(height: 24),
          _Section(
            label: t.settingsSectionAccount,
            isDark: isDark,
            children: [
              if (user == null)
                ListTile(
                  leading: const Icon(Icons.cloud_off_outlined),
                  title: Text(t.settingsSignInToSync),
                  subtitle: Text(t.settingsSyncOff),
                  trailing: const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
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
                const _ItemDivider(),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(t.settingsSignOut),
                  onTap: () => ref.read(supabaseAuthProvider).signOut(),
                ),
                const _ItemDivider(),
                ListTile(
                  key: const Key('settings_delete_account'),
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    t.settingsDeleteAccount,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  onTap: () => context.push('/settings/delete'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.label,
    required this.isDark,
    required this.children,
  });

  final String label;
  final bool isDark;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final borderColor = isDark
        ? const Color(0x12FFFFFF)
        : const Color(0x0F000000);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.92,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Material(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: borderColor, width: 0.5),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _ItemDivider extends StatelessWidget {
  const _ItemDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 0.5, indent: 52);
  }
}
