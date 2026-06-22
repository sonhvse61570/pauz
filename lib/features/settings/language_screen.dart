import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

/// A supported app language, shown by its endonym (native name).
class AppLanguage {
  const AppLanguage(this.code, this.nativeName);
  final String code;
  final String nativeName;
}

const appLanguages = <AppLanguage>[
  AppLanguage('en', 'English'),
  AppLanguage('vi', 'Tiếng Việt'),
  AppLanguage('zh', '中文'),
  AppLanguage('ja', '日本語'),
  AppLanguage('es', 'Español'),
  AppLanguage('he', 'עברית'),
  AppLanguage('ko', '한국어'),
];

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final current = ref.watch(localeProvider).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(t.languageTitle)),
      body: ListView(
        children: [
          for (final lang in appLanguages)
            ListTile(
              key: Key('language_${lang.code}'),
              title: Text(lang.nativeName),
              trailing: lang.code == current
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () =>
                  ref.read(localeProvider.notifier).setLocale(lang.code),
            ),
        ],
      ),
    );
  }
}
