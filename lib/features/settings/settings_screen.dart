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
    return Scaffold(
      appBar: AppBar(title: Text(t.navSettings)),
      body: ListView(
        children: [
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
