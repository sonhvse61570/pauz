import 'package:flutter/material.dart';

import '../../app/env.dart';

/// Wraps [child] with a corner ribbon naming the flavor (DEV / QC) using the
/// flavor's [Env.bannerColor]. Renders [child] untouched on prod.
class FlavorBanner extends StatelessWidget {
  const FlavorBanner({super.key, required this.env, required this.child});

  final Env env;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (env.isProd) return child;
    return Banner(
      message: env.flavor.name.toUpperCase(),
      location: BannerLocation.topEnd,
      color: env.bannerColor,
      child: child,
    );
  }
}
