import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../services/analytics.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  // Pages 0..2 slides; 3 = analytics consent; 4 = notification pre-permission.
  static const _lastIndex = 4;
  // Consent slide sits after the 3 value slides.
  static const _consentIndex = 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool enableReminders}) async {
    // Emit first (synchronously) so completion is recorded even if the user
    // backgrounds the app while the permission prompt / persistence resolves.
    ref.read(analyticsProvider).track(AnalyticsEvent.onboardingCompleted);
    if (enableReminders) {
      await ref.read(reminderEnabledProvider.notifier).set(true);
    }
    await ref.read(onboardingServiceProvider).markDone();
    if (mounted) context.go('/');
  }

  void _next() => _controller.nextPage(
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final slides = <_Slide>[
      _Slide(
        icon: Icons.bolt_outlined,
        title: t.onbSlide1Title,
        body: t.onbSlide1Body,
      ),
      _Slide(
        icon: Icons.bookmark_added_outlined,
        title: t.onbSlide2Title,
        body: t.onbSlide2Body,
      ),
      _Slide(
        icon: Icons.lock_clock_outlined,
        title: t.onbSlide3Title,
        body: t.onbSlide3Body,
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('onb_skip'),
                onPressed: () => _finish(enableReminders: false),
                child: Text(t.onbSkip),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final s in slides) _SlideView(slide: s),
                  _ConsentView(
                    title: t.onbConsentTitle,
                    body: t.onbConsentBody,
                    allowLabel: t.onbConsentAllow,
                    declineLabel: t.onbConsentDecline,
                    onChoose: (allow) async {
                      await ref
                          .read(analyticsConsentProvider.notifier)
                          .set(allow);
                      _next();
                    },
                  ),
                  _PermissionView(title: t.onbPermTitle, body: t.onbPermBody),
                ],
              ),
            ),
            _Dots(count: _lastIndex + 1, index: _page),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _page == _consentIndex
                  ? const SizedBox.shrink() // consent slide has its own buttons
                  : _page < _lastIndex
                  ? SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('onb_next'),
                        onPressed: _next,
                        child: Text(t.onbNext),
                      ),
                    )
                  : Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const Key('onb_enable_reminders'),
                            onPressed: () => _finish(enableReminders: true),
                            child: Text(t.onbEnableReminders),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          key: const Key('onb_maybe_later'),
                          onPressed: () => _finish(enableReminders: false),
                          child: Text(t.onbMaybeLater),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  const _Slide({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});
  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(slide.icon, size: 72, color: AppColors.primary),
          const SizedBox(height: 32),
          Text(
            slide.title,
            style: text.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(slide.body, style: text.bodyLarge, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _PermissionView extends StatelessWidget {
  const _PermissionView({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.notifications_active_outlined,
            size: 72,
            color: AppColors.primary,
          ),
          const SizedBox(height: 32),
          Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(body, style: text.bodyLarge, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ConsentView extends StatelessWidget {
  const _ConsentView({
    required this.title,
    required this.body,
    required this.allowLabel,
    required this.declineLabel,
    required this.onChoose,
  });

  final String title;
  final String body;
  final String allowLabel;
  final String declineLabel;
  final ValueChanged<bool> onChoose;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.insights_outlined,
            size: 72,
            color: AppColors.primary,
          ),
          const SizedBox(height: 32),
          Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(body, style: text.bodyLarge, textAlign: TextAlign.center),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('onb_consent_allow'),
              onPressed: () => onChoose(true),
              child: Text(allowLabel),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('onb_consent_decline'),
            onPressed: () => onChoose(false),
            child: Text(declineLabel),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == index ? 20 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? AppColors.primary : AppColors.textSecondary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
