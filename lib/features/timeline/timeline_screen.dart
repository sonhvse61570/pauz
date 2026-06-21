import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../data/local/converters.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/widgets/snapshot_card.dart';
import 'date_grouping.dart';

class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  String _header(AppLocalizations t, DateTime day, DateTime now) {
    switch (bucketFor(day, now: now)) {
      case DayBucket.today:
        return t.timelineToday;
      case DayBucket.yesterday:
        return t.timelineYesterday;
      case DayBucket.older:
        return DateFormat.MMMMd().format(day);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final all = ref.watch(allSnapshotsProvider);
    final tag = ref.watch(tagFilterProvider);
    final projectId = ref.watch(projectFilterProvider);
    final projects = ref.watch(projectsProvider).value ?? [];
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: Text(t.timelineTitle)),
      body: all.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(t.timelineEmpty)),
        data: (list) {
          final tags = {for (final s in list) ...decodeTags(s.tags)}.toList()
            ..sort();
          // Apply project filter first, then tag filter.
          final projectFiltered = projectId == null
              ? list
              : [
                  for (final s in list)
                    if (s.projectId == projectId) s,
                ];
          final filtered = filterByTag(projectFiltered, tag);
          final groups = groupByDay(filtered, now: now);
          return Column(
            children: [
              if (projects.isNotEmpty)
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: FilterChip(
                          label: Text(t.timelineAllTags),
                          selected: projectId == null,
                          onSelected: (_) => ref
                              .read(projectFilterProvider.notifier)
                              .set(null),
                        ),
                      ),
                      for (final p in projects)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: FilterChip(
                            avatar: CircleAvatar(
                              backgroundColor: Color(
                                int.parse(
                                  'FF${p.color.replaceFirst('#', '')}',
                                  radix: 16,
                                ),
                              ),
                              radius: 7,
                            ),
                            label: Text(p.name),
                            selected: projectId == p.id,
                            onSelected: (_) => ref
                                .read(projectFilterProvider.notifier)
                                .set(projectId == p.id ? null : p.id),
                          ),
                        ),
                    ],
                  ),
                ),
              if (tags.isNotEmpty)
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: FilterChip(
                          label: Text(t.timelineAllTags),
                          selected: tag == null,
                          onSelected: (_) =>
                              ref.read(tagFilterProvider.notifier).setTag(null),
                        ),
                      ),
                      for (final tg in tags)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: FilterChip(
                            label: Text(tg),
                            selected: tag == tg,
                            onSelected: (_) =>
                                ref.read(tagFilterProvider.notifier).setTag(tg),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: groups.isEmpty
                    ? Center(child: Text(t.timelineEmpty))
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final g in groups) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                              child: Text(
                                _header(t, g.day, now),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            for (final s in g.items)
                              SnapshotCard(
                                snapshot: s,
                                onTap: () => context.go('/snapshot/${s.id}'),
                              ),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
