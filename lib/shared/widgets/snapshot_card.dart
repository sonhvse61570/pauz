import 'package:flutter/material.dart';
import '../../app/text_styles.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../data/local/database.dart';
import '../../l10n/app_localizations.dart';

class SnapshotCard extends StatelessWidget {
  const SnapshotCard({
    super.key,
    required this.snapshot,
    this.onTap,
    this.trailing,
  });
  final Snapshot snapshot;
  final VoidCallback? onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tok = context.tokens;
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(width: 0.5, color: tok.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      snapshot.task,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.cardTitle.copyWith(color: textPrimary),
                    ),
                  ),
                  if (trailing != null)
                    Text(
                      trailing!,
                      style: TextStyle(fontSize: 12, color: tok.secondaryText),
                    ),
                ],
              ),
              if ((snapshot.nextStep ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      AppLocalizations.of(context).cardNextPrefix,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tok.nextAccent,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        snapshot.nextStep!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: tok.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
