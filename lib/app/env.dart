import 'package:flutter/material.dart';

enum Flavor { dev, qc, prod }

@immutable
class Env {
  // ignore: unused_element
  const Env._({
    required this.flavor,
    required this.appName,
    required this.bannerColor,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.appGroupId,
  });

  const Env.dev()
    : flavor = Flavor.dev,
      appName = 'Pauz Dev',
      bannerColor = const Color(0xFFB7472A),
      supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED'),
      supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED'),
      appGroupId = 'group.app.pauz.dev';

  const Env.qc()
    : flavor = Flavor.qc,
      appName = 'Pauz QC',
      bannerColor = const Color(0xFF1D9E75),
      supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED'),
      supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED'),
      appGroupId = 'group.app.pauz.qc';

  const Env.prod()
    : flavor = Flavor.prod,
      appName = 'Pauz',
      bannerColor = const Color(0xFF534AB7),
      supabaseUrl = const String.fromEnvironment('SUPABASE_URL_PROD'),
      supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_PROD'),
      appGroupId = 'group.app.pauz';

  final Flavor flavor;
  final String appName;
  final Color bannerColor;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String appGroupId;

  bool get showBanner => flavor != Flavor.prod;
}
