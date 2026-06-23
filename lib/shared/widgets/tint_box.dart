import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';

enum TintVariant { primary, success }

/// Soft tinted container used for the confirm widget-hint and the resume
/// next-step hero. Background + 0.5px border come from [AppTokens].
class TintBox extends StatelessWidget {
  const TintBox({
    super.key,
    required this.child,
    this.variant = TintVariant.primary,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final TintVariant variant;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens;
    final isSuccess = variant == TintVariant.success;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isSuccess ? tok.tintSuccessBg : tok.tintPrimaryBg,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(
          width: 0.5,
          color: isSuccess ? tok.tintSuccessBorder : tok.tintPrimaryBorder,
        ),
      ),
      child: child,
    );
  }
}
