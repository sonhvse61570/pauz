import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/shared/widgets/stat_card.dart';

void main() {
  testWidgets('StatCard shows label and value', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: const Scaffold(
          body: Row(
            children: [StatCard(label: 'Focus today', value: '3h 42m')],
          ),
        ),
      ),
    );
    expect(find.text('Focus today'), findsOneWidget);
    expect(find.text('3h 42m'), findsOneWidget);
  });
}
