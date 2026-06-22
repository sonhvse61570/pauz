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
    required this.posthogApiKey,
    required this.posthogHost,
    required this.sentryDsn,
  });

  const Env.dev()
    : flavor = Flavor.dev,
      appName = 'Pauz Dev',
      bannerColor = const Color(0xFFB7472A),
      supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED'),
      supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED'),
      appGroupId = 'group.app.pauz.dev',
      posthogApiKey = const String.fromEnvironment('POSTHOG_KEY_SHARED'),
      posthogHost = const String.fromEnvironment(
        'POSTHOG_HOST',
        defaultValue: 'https://us.i.posthog.com',
      ),
      sentryDsn = const String.fromEnvironment('SENTRY_DSN_SHARED');

  const Env.qc()
    : flavor = Flavor.qc,
      appName = 'Pauz QC',
      bannerColor = const Color(0xFF1D9E75),
      supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED'),
      supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED'),
      appGroupId = 'group.app.pauz.qc',
      posthogApiKey = const String.fromEnvironment('POSTHOG_KEY_SHARED'),
      posthogHost = const String.fromEnvironment(
        'POSTHOG_HOST',
        defaultValue: 'https://us.i.posthog.com',
      ),
      sentryDsn = const String.fromEnvironment('SENTRY_DSN_SHARED');

  const Env.prod()
    : flavor = Flavor.prod,
      appName = 'Pauz',
      bannerColor = const Color(0xFF534AB7),
      supabaseUrl = const String.fromEnvironment('SUPABASE_URL_PROD'),
      supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_PROD'),
      appGroupId = 'group.app.pauz',
      posthogApiKey = const String.fromEnvironment('POSTHOG_KEY_PROD'),
      posthogHost = const String.fromEnvironment(
        'POSTHOG_HOST',
        defaultValue: 'https://us.i.posthog.com',
      ),
      sentryDsn = const String.fromEnvironment('SENTRY_DSN_PROD');

  /// Test-only: lets unit tests vary individual fields. Not used at runtime.
  const Env.test({
    this.flavor = Flavor.dev,
    this.appName = 'Pauz Test',
    this.bannerColor = const Color(0xFFB7472A),
    this.supabaseUrl = '',
    this.supabaseAnonKey = '',
    this.appGroupId = 'group.app.pauz.test',
    this.posthogApiKey = '',
    this.posthogHost = 'https://us.i.posthog.com',
    this.sentryDsn = '',
  });

  final Flavor flavor;
  final String appName;
  final Color bannerColor;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String appGroupId;
  final String posthogApiKey;
  final String posthogHost;
  final String sentryDsn;

  bool get showBanner => flavor != Flavor.prod;
  bool get isProd => flavor == Flavor.prod;
}
