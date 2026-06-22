// lib/features/settings/delete_account_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final confirmed = _controller.text == t.deleteConfirmWord;

    Future<void> onDelete() async {
      setState(() => _busy = true);
      final messenger = ScaffoldMessenger.of(context);
      try {
        await ref.read(accountServiceProvider).deleteAccount();
        // Router redirect (cleared onboarding flag + signed out) handles nav.
      } catch (_) {
        if (!mounted) return;
        setState(() => _busy = false);
        messenger.showSnackBar(SnackBar(content: Text(t.deleteError)));
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.deleteTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.deleteWarning, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
            TextField(
              key: const Key('delete_confirm_field'),
              controller: _controller,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: t.deleteConfirmHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('delete_confirm_button'),
              style: FilledButton.styleFrom(backgroundColor: scheme.error),
              onPressed: (confirmed && !_busy) ? onDelete : null,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(t.deleteButton),
            ),
          ],
        ),
      ),
    );
  }
}
