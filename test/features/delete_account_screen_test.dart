// test/features/delete_account_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/features/settings/delete_account_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';

void main() {
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeleteAccountScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('delete button is disabled until DELETE is typed', (
    tester,
  ) async {
    await pump(tester);
    final button = find.byKey(const Key('delete_confirm_button'));
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('delete_confirm_field')),
      'nope',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('delete_confirm_field')),
      'DELETE',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });
}
