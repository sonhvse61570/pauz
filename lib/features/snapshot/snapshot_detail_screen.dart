import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../data/local/converters.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../services/analytics.dart';
import '../../shared/extensions/datetime_ext.dart';

class SnapshotDetailScreen extends ConsumerWidget {
  const SnapshotDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final snap = ref.watch(snapshotByIdProvider(id));
    return Scaffold(
      appBar: AppBar(),
      body: snap.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _NotFound(t: t),
        data: (s) {
          if (s == null) return _NotFound(t: t);
          final now = DateTime.now().millisecondsSinceEpoch;
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.task,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      t.resumePausedAgo(
                        relativeTime(t, s.createdAt, nowMillis: now),
                      ),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                if (s.projectId != null)
                  ref
                      .watch(projectsProvider)
                      .maybeWhen(
                        data: (projects) {
                          final p = projects
                              .where((p) => p.id == s.projectId)
                              .firstOrNull;
                          if (p == null) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Chip(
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
                            ),
                          );
                        },
                        orElse: () => const SizedBox.shrink(),
                      ),
                if ((s.progress ?? '').isNotEmpty) ...[
                  const SizedBox(height: 30),
                  Text(
                    t.resumeWhereLeftOff.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.progress!,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if ((s.nextStep ?? '').isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(kCardRadius),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.resumeNextStep.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.nextStep!,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                ...() {
                  final links = decodeLinks(s.links);
                  if (links.isEmpty) return const <Widget>[];
                  return [
                    const SizedBox(height: 24),
                    Text(
                      t.detailLinks.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final link in links)
                      ListTile(
                        key: Key('link_${link.url}'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.link, size: 20),
                        title: Text(link.label),
                        onTap: () async {
                          final launch = ref.read(launchUrlProvider);
                          final messenger = ScaffoldMessenger.of(context);
                          var ok = false;
                          try {
                            ok = await launch(Uri.parse(link.url));
                          } catch (_) {
                            ok = false;
                          }
                          if (!ok) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(t.linkOpenError)),
                            );
                          }
                        },
                      ),
                  ];
                }(),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                  onPressed: () async {
                    await ref.read(snapshotRepositoryProvider).markResumed(id);
                    ref
                        .read(analyticsProvider)
                        .track(AnalyticsEvent.snapshotResumed);
                    if (context.mounted) context.go('/');
                  },
                  child: Text(t.resumeStart),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.t});
  final AppLocalizations t;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t.resumeNotFound),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.go('/'),
            child: Text(t.resumeBackHome),
          ),
        ],
      ),
    );
  }
}
