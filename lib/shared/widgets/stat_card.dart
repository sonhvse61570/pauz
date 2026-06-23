import 'package:flutter/material.dart';
import '../../app/text_styles.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.accent,
  });
  final String label;
  final String value;
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tok = context.tokens;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(width: 0.5, color: tok.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: tok.secondaryText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppText.statValue.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
            ),
            if (accent != null) ...[
              const SizedBox(height: 6),
              Text(
                accent!,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
