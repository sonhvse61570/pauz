import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/env.dart';
import 'package:pauz/shared/widgets/flavor_banner.dart';

void main() {
  testWidgets('shows a DEV ribbon on the dev flavor', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FlavorBanner(env: Env.dev(), child: SizedBox()),
      ),
    );
    final banner = tester.widget<Banner>(find.byType(Banner));
    expect(banner.message, 'DEV');
    expect(banner.location, BannerLocation.topEnd);
  });

  testWidgets('renders no ribbon on the prod flavor', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FlavorBanner(env: Env.prod(), child: SizedBox()),
      ),
    );
    expect(find.byType(Banner), findsNothing);
  });
}
