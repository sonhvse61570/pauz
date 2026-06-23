import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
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

    // OAuth completes out-of-process (browser → deep link), so sign-in success
    // arrives asynchronously via the auth stream rather than from the button's
    // future. Pop back to where this screen was opened from once a user lands.
    ref.listen(authStateProvider, (prev, next) {
      if (next.value != null && context.canPop()) context.pop();
    });

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: context.tokens.ctaShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [_Bar(), SizedBox(width: 6), _Bar()],
                ),
              ),
              const SizedBox(height: 18),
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
              // Sign in with Apple is deferred until an Apple Developer account
              // exists. To re-enable: add a FilledButton (key 'auth_apple')
              // calling ref.read(supabaseAuthProvider).signInWithApple — the
              // wrapper method and the authContinueApple ARB key already exist.
              FilledButton(
                key: const Key('auth_google'),
                onPressed: () =>
                    _run(ref.read(supabaseAuthProvider).signInWithGoogle),
                child: Text(t.authContinueGoogle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar();
  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 28,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
