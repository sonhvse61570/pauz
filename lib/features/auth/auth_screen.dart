import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _error = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _error = false);
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              Text(
                'Pauz',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                t.authTagline,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const Spacer(),
              if (_error) ...[
                Text(
                  t.authError,
                  style: const TextStyle(color: Color(0xFFB7472A)),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                key: const Key('auth_apple'),
                onPressed: () => _run(ref.read(supabaseAuthProvider).signInWithApple),
                child: Text(t.authContinueApple),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                key: const Key('auth_google'),
                onPressed: () => _run(ref.read(supabaseAuthProvider).signInWithGoogle),
                child: Text(t.authContinueGoogle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
