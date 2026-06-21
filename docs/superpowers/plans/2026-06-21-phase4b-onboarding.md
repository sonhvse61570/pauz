# Phase 4b — Onboarding Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A first-run 3-slide onboarding ending with a notification pre-permission step, shown once and gated by a persisted flag, emitting `onboarding_completed`.

**Architecture:** An `OnboardingService` wraps the existing settings Hive box with `isDone()`/`markDone()`. `buildRouter` gains a redirect that sends users without the flag to `/onboarding`. `OnboardingScreen` is a `PageView` (3 value slides + 1 pre-permission slide) that, on finish, enables reminders (optional), marks onboarding done, emits the event, and routes home.

**Tech Stack:** Flutter, Riverpod 3, go_router, Hive (existing settings box), gen-l10n ARB, `analyticsProvider` (from 4a).

## Global Constraints

- All user-facing strings live in ARB (`lib/l10n/app_en.arb` + `app_vi.arb`); regenerate with `fvm flutter gen-l10n`. Other locales (zh/ja/es/he) are filled in 4d.
- Copy in English (en) drafted from branding: tagline "Pause the chaos. Resume with clarity."
- No `Co-Authored-By` trailer in commits. Run via `fvm flutter ...`.
- Onboarding shows exactly once; the flag persists in the `settings` box under key `onboarding_done`.
- Reuse `reminderEnabledProvider.notifier.set(true)` to request notification permission (it already triggers the OS prompt) — do not add a second permission path.
- `analyticsProvider` + `AnalyticsEvent.onboardingCompleted` already exist (Phase 4a).

---

### Task 1: OnboardingService + provider

**Files:**
- Create: `lib/services/onboarding_service.dart`
- Modify: `lib/providers/providers.dart`
- Test: `test/services/onboarding_service_test.dart`

**Interfaces:**
- Produces:
  - `class OnboardingService { OnboardingService(Box<String> box); bool isDone(); Future<void> markDone(); }` (key `onboarding_done`, `'true'`/absent).
  - `final onboardingServiceProvider = Provider<OnboardingService>(...)` built from `settingsBoxProvider`.

- [ ] **Step 1: Write the failing test**

Create `test/services/onboarding_service_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/services/onboarding_service.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_onboarding_test');
    box = await Hive.openBox<String>('onboarding_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  test('isDone is false until markDone is called', () async {
    final s = OnboardingService(box);
    expect(s.isDone(), isFalse);
    await s.markDone();
    expect(s.isDone(), isTrue);
  });

  test('markDone persists across new service instances on the same box', () async {
    await OnboardingService(box).markDone();
    expect(OnboardingService(box).isDone(), isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/services/onboarding_service_test.dart`
Expected: FAIL — `onboarding_service.dart` does not exist.

- [ ] **Step 3: Implement the service**

Create `lib/services/onboarding_service.dart`:

```dart
import 'package:hive/hive.dart';

/// Persists whether the first-run onboarding has been completed, in the shared
/// `settings` Hive box.
class OnboardingService {
  OnboardingService(this._box);

  static const _key = 'onboarding_done';
  final Box<String> _box;

  bool isDone() => _box.get(_key) == 'true';

  Future<void> markDone() => _box.put(_key, 'true');
}
```

- [ ] **Step 4: Add the provider**

In `lib/providers/providers.dart`, add the import alongside the other service imports:

```dart
import '../services/onboarding_service.dart';
```

Add the provider after `settingsBoxProvider`/`deviceUserProvider` (any spot after `settingsBoxProvider`):

```dart
final onboardingServiceProvider = Provider<OnboardingService>(
  (ref) => OnboardingService(ref.watch(settingsBoxProvider)),
);
```

- [ ] **Step 5: Run test to verify it passes**

Run: `fvm flutter test test/services/onboarding_service_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/services/onboarding_service.dart lib/providers/providers.dart test/services/onboarding_service_test.dart
git commit -m "feat(onboarding): OnboardingService flag + provider"
```

---

### Task 2: Router redirect + /onboarding route

**Files:**
- Modify: `lib/app/router.dart`
- Modify: `lib/providers/providers.dart` (routerProvider passes the flag)
- Create: `lib/features/onboarding/onboarding_screen.dart` (stub for routing; full UI in Task 4)
- Test: `test/features/onboarding_redirect_test.dart`

**Interfaces:**
- Consumes: `OnboardingService.isDone` (Task 1).
- Produces: `buildRouter({bool Function()? isOnboardingDone})` redirect → `/onboarding` when not done; a `/onboarding` route rendering `OnboardingScreen`.

- [ ] **Step 1: Create a minimal OnboardingScreen stub (replaced in Task 4)**

Create `lib/features/onboarding/onboarding_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Scaffold(body: Center(child: Text('Onboarding')));
  }
}
```

- [ ] **Step 2: Write the failing redirect test**

Create `test/features/onboarding_redirect_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/router.dart';

void main() {
  testWidgets('redirects to /onboarding when not done', (tester) async {
    final router = buildRouter(isOnboardingDone: () => false);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/onboarding');
  });

  testWidgets('stays on home when onboarding is done', (tester) async {
    final router = buildRouter(isOnboardingDone: () => true);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/');
  });
}
```

> The home branch builds the bottom-nav scaffold which needs localization delegates; wrap is unnecessary here because we only assert the resolved path, not render text. If the test throws on missing `AppLocalizations`, add `localizationsDelegates`/`supportedLocales` to `MaterialApp.router` using `AppLocalizations.localizationsDelegates` / `.supportedLocales`.

- [ ] **Step 3: Run test to verify it fails**

Run: `fvm flutter test test/features/onboarding_redirect_test.dart`
Expected: FAIL — `buildRouter` takes no arguments / no `/onboarding` route.

- [ ] **Step 4: Add the redirect + route**

In `lib/app/router.dart`, add the import:

```dart
import '../features/onboarding/onboarding_screen.dart';
```

Change the signature and add `redirect` + the route:

```dart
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
      GoRoute(
        path: '/onboarding',
        builder: (c, s) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
```

(Leave the rest of the routes list unchanged; the new `GoRoute` is added as the first entry.)

- [ ] **Step 5: Wire the flag through routerProvider**

In `lib/providers/providers.dart`, replace:

```dart
final routerProvider = Provider<GoRouter>((ref) => buildRouter());
```

with:

```dart
final routerProvider = Provider<GoRouter>((ref) {
  final onboarding = ref.watch(onboardingServiceProvider);
  return buildRouter(isOnboardingDone: onboarding.isDone);
});
```

- [ ] **Step 6: Run test to verify it passes**

Run: `fvm flutter test test/features/onboarding_redirect_test.dart`
Expected: PASS. If it fails on missing localizations, apply the note in Step 2.

- [ ] **Step 7: Commit**

```bash
git add lib/app/router.dart lib/providers/providers.dart lib/features/onboarding/onboarding_screen.dart test/features/onboarding_redirect_test.dart
git commit -m "feat(onboarding): route + redirect gating on the onboarding_done flag"
```

---

### Task 3: Onboarding ARB strings (en + vi)

**Files:**
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb`
- Regenerate: `lib/l10n/app_localizations*.dart` (via `gen-l10n`)

**Interfaces:**
- Produces ARB keys (used by Task 4): `onbSlide1Title`, `onbSlide1Body`, `onbSlide2Title`, `onbSlide2Body`, `onbSlide3Title`, `onbSlide3Body`, `onbPermTitle`, `onbPermBody`, `onbEnableReminders`, `onbMaybeLater`, `onbNext`, `onbGetStarted`, `onbSkip`.

- [ ] **Step 1: Add the English strings**

In `lib/l10n/app_en.arb`, add before the closing `}` (append after the last existing key, adding a comma to that key):

```json
  "onbSlide1Title": "Pause the chaos.",
  "onbSlide1Body": "Getting interrupted costs you ~23 minutes to refocus. Pauz saves your place so you don't lose it.",
  "onbSlide2Title": "Capture in 30 seconds.",
  "onbSlide2Body": "Three quick fields — what you're doing, where you got to, the next step. That's your snapshot.",
  "onbSlide3Title": "Resume with clarity.",
  "onbSlide3Body": "Tap the Lock Screen widget and you're back in flow in under five seconds.",
  "onbPermTitle": "Stay on track",
  "onbPermBody": "A gentle nudge after an interruption helps you come back. We send at most two a day — never spammy.",
  "onbEnableReminders": "Enable reminders",
  "onbMaybeLater": "Maybe later",
  "onbNext": "Next",
  "onbGetStarted": "Get started",
  "onbSkip": "Skip"
```

- [ ] **Step 2: Add the Vietnamese strings**

In `lib/l10n/app_vi.arb`, add the matching keys (append, comma the prior last key):

```json
  "onbSlide1Title": "Tạm dừng sự hỗn loạn.",
  "onbSlide1Body": "Mỗi lần bị ngắt quãng tốn khoảng 23 phút để lấy lại tập trung. Pauz giữ lại mạch làm việc cho bạn.",
  "onbSlide2Title": "Lưu lại trong 30 giây.",
  "onbSlide2Body": "Ba trường nhanh gọn — đang làm gì, đến đâu, bước tiếp theo. Đó là snapshot của bạn.",
  "onbSlide3Title": "Quay lại rõ ràng.",
  "onbSlide3Body": "Chạm widget trên màn hình khóa và trở lại mạch làm việc trong chưa đầy năm giây.",
  "onbPermTitle": "Giữ đúng nhịp",
  "onbPermBody": "Một lời nhắc nhẹ nhàng sau khi bị gián đoạn giúp bạn quay lại. Tối đa hai lần mỗi ngày — không làm phiền.",
  "onbEnableReminders": "Bật nhắc nhở",
  "onbMaybeLater": "Để sau",
  "onbNext": "Tiếp tục",
  "onbGetStarted": "Bắt đầu",
  "onbSkip": "Bỏ qua"
```

- [ ] **Step 3: Regenerate localizations**

Run: `fvm flutter gen-l10n`
Expected: exit 0; `lib/l10n/app_localizations*.dart` updated with the new getters.

- [ ] **Step 4: Verify analyze is clean (generated getters resolve)**

Run: `fvm flutter analyze lib/l10n`
Expected: No issues.

- [ ] **Step 5: Commit**

```bash
git add lib/l10n/app_en.arb lib/l10n/app_vi.arb lib/l10n/app_localizations*.dart
git commit -m "i18n(onboarding): en + vi strings for the onboarding flow"
```

---

### Task 4: OnboardingScreen UI + completion

**Files:**
- Modify: `lib/features/onboarding/onboarding_screen.dart`
- Test: `test/features/onboarding_screen_test.dart`

**Interfaces:**
- Consumes: ARB getters (Task 3), `onboardingServiceProvider` (Task 1), `reminderEnabledProvider` (existing), `analyticsProvider` + `AnalyticsEvent.onboardingCompleted` (4a), `routerProvider`/`context.go`.
- Produces: completing the flow calls `markDone()`, emits `onboarding_completed`, optionally enables reminders, and navigates to `/`.

- [ ] **Step 1: Write the failing widget test**

Create `test/features/onboarding_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/features/onboarding/onboarding_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/analytics.dart';

class RecordingAnalytics implements Analytics {
  final List<String> events = [];
  @override
  void track(String event, [Map<String, Object?> props = const {}]) =>
      events.add(event);
  @override
  void setUser(String? id) {}
  @override
  void reset() {}
}

void main() {
  late Box<String> box;
  setUp(() async {
    Hive.init('./.dart_tool/hive_onb_screen_test');
    box = await Hive.openBox<String>('onb_screen_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  testWidgets('advancing through slides completes onboarding + emits event',
      (tester) async {
    final analytics = RecordingAnalytics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsBoxProvider.overrideWithValue(box),
          analyticsProvider.overrideWithValue(analytics),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Walk to the last page via the Next button (3 slides → pre-permission).
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('onb_next')));
      await tester.pumpAndSettle();
    }

    // Finish with "Maybe later" (skips reminders, still completes).
    await tester.tap(find.byKey(const Key('onb_maybe_later')));
    await tester.pumpAndSettle();

    expect(analytics.events, contains(AnalyticsEvent.onboardingCompleted));
    expect(box.get('onboarding_done'), 'true');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `fvm flutter test test/features/onboarding_screen_test.dart`
Expected: FAIL — stub screen has no `onb_next`/`onb_maybe_later` keys.

- [ ] **Step 3: Implement the full screen**

Replace `lib/features/onboarding/onboarding_screen.dart`:

```dart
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool enableReminders}) async {
    if (enableReminders) {
      await ref.read(reminderEnabledProvider.notifier).set(true);
    }
    await ref.read(onboardingServiceProvider).markDone();
    ref.read(analyticsProvider).track(AnalyticsEvent.onboardingCompleted);
    if (mounted) context.go('/');
  }

  void _next() => _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final slides = <(_Slide)>[
      _Slide(icon: Icons.bolt_outlined, title: t.onbSlide1Title, body: t.onbSlide1Body),
      _Slide(icon: Icons.bookmark_added_outlined, title: t.onbSlide2Title, body: t.onbSlide2Body),
      _Slide(icon: Icons.lock_clock_outlined, title: t.onbSlide3Title, body: t.onbSlide3Body),
    ];
    const lastIndex = 3; // 0..2 slides, 3 = pre-permission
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
                  _PermissionView(
                    title: t.onbPermTitle,
                    body: t.onbPermBody,
                  ),
                ],
              ),
            ),
            _Dots(count: lastIndex + 1, index: _page),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _page < lastIndex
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
          Text(slide.title, style: text.headlineSmall, textAlign: TextAlign.center),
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
          const Icon(Icons.notifications_active_outlined, size: 72, color: AppColors.primary),
          const SizedBox(height: 32),
          Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(body, style: text.bodyLarge, textAlign: TextAlign.center),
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
```

> The `reminderEnabledProvider.notifier.set(true)` call triggers the OS prompt via `ReminderService.setEnabled`. In the widget test no platform plugin is registered, so the test takes the "Maybe later" path (no reminder enable) to avoid the platform channel.

- [ ] **Step 4: Run test to verify it passes**

Run: `fvm flutter test test/features/onboarding_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `fvm flutter analyze lib/features/onboarding`
Expected: No issues.

- [ ] **Step 6: Commit**

```bash
git add lib/features/onboarding/onboarding_screen.dart test/features/onboarding_screen_test.dart
git commit -m "feat(onboarding): 3-slide flow + pre-permission step, emits onboarding_completed"
```

---

### Task 5: Full-suite verification

- [ ] **Step 1: Run analyze + the whole suite**

Run: `fvm flutter analyze && fvm flutter test`
Expected: no analyzer issues; all tests pass (including pre-existing).

- [ ] **Step 2: Commit any incidental fixes** (only if needed)

```bash
git add -A && git commit -m "test(onboarding): green full suite"
```

---

## Self-Review

**Spec coverage (4b section of master spec):**
- 3-slide PageView (value / how / resume) → Task 4 ✓
- Notification pre-permission slide reusing reminder permission → Task 4 (`_finish(enableReminders: true)` → `reminderEnabledProvider`) ✓
- `onboarding_done` flag + router redirect → Tasks 1 + 2 ✓
- Emits `onboarding_completed` → Task 4 ✓
- Copy in ARB en + vi → Task 3 ✓

**Placeholder scan:** none — full code in every step.

**Type consistency:** `OnboardingService.isDone()/markDone()`, `onboardingServiceProvider`, `buildRouter({bool Function()? isOnboardingDone})`, ARB getter names (`onb*`) used consistently across Tasks 1–4. Widget keys `onb_next`/`onb_maybe_later`/`onb_enable_reminders`/`onb_skip` match between Task 4 UI and its test.
