import 'package:flutter/material.dart';

enum Flavor { dev, qc, prod }

@immutable
class Env {
  // ignore: unused_element
  const Env._({
    required this.flavor,
    required this.appName,
    required this.bannerColor,
  });

  const Env.dev()
      : flavor = Flavor.dev,
        appName = 'Pauz Dev',
        bannerColor = const Color(0xFFB7472A);

  const Env.qc()
      : flavor = Flavor.qc,
        appName = 'Pauz QC',
        bannerColor = const Color(0xFF1D9E75);

  const Env.prod()
      : flavor = Flavor.prod,
        appName = 'Pauz',
        bannerColor = const Color(0xFF534AB7);

  final Flavor flavor;
  final String appName;
  final Color bannerColor;

  bool get showBanner => flavor != Flavor.prod;
}
