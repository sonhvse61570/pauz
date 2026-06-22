import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/extensions/datetime_ext.dart';
import '../../shared/widgets/snapshot_card.dart';
import '../../shared/widgets/stat_card.dart';
import '../stats/today_stats.dart';
import 'greeting.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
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
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          children: [
            Text(
              greeting,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
            ),
            Text(
              DateFormat.MMMMEEEEd().format(now),
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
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
            FilledButton.icon(
              onPressed: () => context.push('/snapshot/create'),
              icon: const Icon(Icons.pause),
              label: Text(t.homeSnapshotNow),
            ),
            const SizedBox(height: 22),
            Text(
              t.homeRecent.toUpperCase(),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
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
