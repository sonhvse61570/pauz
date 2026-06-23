import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';

/// The mockup's large primary call-to-action: 56px tall, 16px radius, primary
/// fill, soft purple glow. Used for "Snapshot now" and "Save".
class PrimaryCta extends StatelessWidget {
  const PrimaryCta({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final style = FilledButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(56),
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: enabled ? context.tokens.ctaShadow : const [],
      ),
      child: icon != null
          ? FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 20),
              label: Text(label),
              style: style,
            )
          : FilledButton(
              onPressed: onPressed,
              style: style,
              child: Text(label),
            ),
    );
  }
}
