import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/l10n/app_localizations.dart';

void main() {
  testWidgets('en + vi load and resolve a known key', (tester) async {
    for (final locale in const [Locale('en'), Locale('vi')]) {
      late AppLocalizations t;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              t = AppLocalizations.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(t.appTitle, 'Pauz');
      expect(t.navHome, isNotEmpty);
    }
  });
}
