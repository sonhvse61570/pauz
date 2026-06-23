import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/text_styles.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../data/local/converters.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../services/analytics.dart';
import '../../shared/extensions/datetime_ext.dart';
import '../../shared/widgets/tint_box.dart';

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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(s.task, style: AppText.taskHero)),
                    if (s.status == 'active')
                      IconButton(
                        key: const Key('edit_snapshot'),
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: t.detailEdit,
                        onPressed: () => context.push('/snapshot/$id/edit'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: context.tokens.secondaryText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      t.resumePausedAgo(
                        relativeTime(t, s.createdAt, nowMillis: now),
                      ),
                      style: TextStyle(color: context.tokens.secondaryText),
                    ),
                  ],
                ),
                if ((s.progress ?? '').isNotEmpty) ...[
                  const SizedBox(height: 30),
                  Text(
                    t.resumeWhereLeftOff.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.tokens.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.progress!,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: context.tokens.secondaryText,
                    ),
                  ),
                ],
                if ((s.nextStep ?? '').isNotEmpty) ...[
                  const SizedBox(height: 24),
                  TintBox(
                    variant: TintVariant.success,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.resumeNextStep.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(s.nextStep!, style: AppText.nextStepHero),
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
