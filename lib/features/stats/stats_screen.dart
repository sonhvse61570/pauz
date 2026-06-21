import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/extensions/datetime_ext.dart';
import '../../shared/widgets/stat_card.dart';
import 'period_stats.dart';
import 'tag_bar_chart.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final period = ref.watch(statsPeriodProvider);
    final stats = ref.watch(statsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t.navStats)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<StatsPeriod>(
            segments: [
              ButtonSegment(
                value: StatsPeriod.today,
                label: Text(t.statsPeriodToday),
              ),
              ButtonSegment(
                value: StatsPeriod.week,
                label: Text(t.statsPeriodWeek),
              ),
              ButtonSegment(
                value: StatsPeriod.all,
                label: Text(t.statsPeriodAll),
              ),
            ],
            selected: {period},
            onSelectionChanged: (s) =>
                ref.read(statsPeriodProvider.notifier).set(s.first),
          ),
          const SizedBox(height: 16),
          if (stats.interruptCount == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(t.statsEmpty, textAlign: TextAlign.center),
              ),
            )
          else ...[
            Row(
              children: [
                StatCard(
                  label: t.statsFocusTime,
                  value: focusLabel(stats.focusTime),
                ),
                const SizedBox(width: 12),
                StatCard(
                  label: t.statsInterrupts,
                  value: '${stats.interruptCount}×',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                StatCard(
                  label: t.statsAvgInterrupt,
                  value: focusLabel(stats.avgInterrupt),
                ),
                const SizedBox(width: 12),
                const Expanded(child: SizedBox()),
              ],
            ),
            if (stats.tagCounts.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                t.statsByTag,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              TagBarChart(counts: stats.tagCounts),
            ],
          ],
        ],
      ),
    );
  }
}
