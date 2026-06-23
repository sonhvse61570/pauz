import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/text_styles.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/extensions/datetime_ext.dart';
import '../../shared/widgets/primary_cta.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/snapshot_card.dart';
import '../../shared/widgets/stat_card.dart';
import '../stats/today_stats.dart';
import 'greeting.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final tok = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final recent = ref.watch(recentSnapshotsProvider);
    final now = DateTime.now();
    final name =
        ref.watch(authStateProvider).value?.userMetadata?['full_name']
            as String?;
    final greeting = greetingText(
      hour: now.hour,
      morning: t.homeGreetingMorning,
      afternoon: t.homeGreetingAfternoon,
      evening: t.homeGreetingEvening,
      name: name,
    );
    final initial = (name == null || name.trim().isEmpty)
        ? '?'
        : name.trim().characters.first.toUpperCase();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting,
                        style: AppText.greetingTitle.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat.MMMMEEEEd().format(now),
                        style: TextStyle(
                          fontSize: 14,
                          color: tok.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    border: Border.all(width: 0.5, color: tok.cardBorder),
                  ),
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: tok.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            recent.maybeWhen(
              data: (list) {
                final today = snapshotsOn(list, now);
                final stats = TodayStats.compute(today);
                return Row(
                  children: [
                    StatCard(
                      label: t.homeFocusToday,
                      value: focusLabel(stats.focusTime),
                    ),
                    const SizedBox(width: 12),
                    StatCard(
                      label: t.homeInterrupted,
                      value: '${stats.interruptCount}×',
                    ),
                  ],
                );
              },
              orElse: () => const SizedBox(height: 92),
            ),
            const SizedBox(height: 18),
            PrimaryCta(
              label: t.homeSnapshotNow,
              icon: Icons.pause,
              onPressed: () => context.push('/snapshot/create'),
            ),
            const SizedBox(height: 22),
            SectionHeader(
              label: t.homeRecent,
              actionLabel: t.homeSeeAll,
              onAction: () => context.go('/timeline'),
            ),
            const SizedBox(height: 12),
            recent.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (_, _) => Text(t.homeEmpty),
              data: (list) => list.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(t.homeEmpty, textAlign: TextAlign.center),
                    )
                  : Column(
                      children: [
                        for (final s in list)
                          SnapshotCard(
                            snapshot: s,
                            trailing: relativeTime(
                              t,
                              s.createdAt,
                              nowMillis: now.millisecondsSinceEpoch,
                            ),
                            onTap: () => context.push('/snapshot/${s.id}'),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
