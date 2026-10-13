import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/become_sponsor_cta_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_hero_block.dart';

import 'sponsor_fakes.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

Future<void> _pumpHero(
  WidgetTester tester, {
  SponsorProfile? page,
  double? entryPrice = 500,
}) => _pump(
  tester,
  BrandHeroBlock(
    page: page ?? sponsorProfileFixture(),
    entryPrice: entryPrice,
    onBecomeSponsor: () {},
  ),
);

void main() {
  group('the tag beside the mark', () {
    testWidgets('a verified brand is an official partner in its industry', (
      tester,
    ) async {
      await _pumpHero(tester);

      expect(find.text('OFFICIAL PARTNER · AVIATION · TRAVEL'), findsOneWidget);
    });

    testWidgets('a restricted brand shows its industry alone', (tester) async {
      // Public, but not in good standing: the page still renders, without
      // the claim.
      await _pumpHero(
        tester,
        page: sponsorProfileFixture().copyWith(isVerified: false),
      );

      expect(find.text('AVIATION · TRAVEL'), findsOneWidget);
      expect(find.textContaining('OFFICIAL PARTNER'), findsNothing);
    });
  });

  testWidgets('the mark is set at the design\'s 34 px', (tester) async {
    await _pumpHero(tester);

    expect(tester.widget<Text>(find.text('NORDWING')).style?.fontSize, 34);
  });

  group('the price of a page like this', () {
    testWidgets('the hero quotes the cheapest self-serve tier', (tester) async {
      await _pumpHero(tester, entryPrice: 750);

      expect(find.text('From ◎750 per event'), findsOneWidget);
    });

    testWidgets('with no price yet the hero quotes none', (tester) async {
      // A number from a template is how a page comes to promise a price the
      // server does not charge.
      await _pumpHero(tester, entryPrice: null);

      expect(find.textContaining('per event'), findsNothing);
      expect(find.text('Become a sponsor'), findsOneWidget);
    });

    testWidgets('the call to action quotes the same figure', (tester) async {
      await _pump(
        tester,
        BecomeSponsorCtaBlock(entryPrice: 2500, onPressed: () {}),
      );

      expect(find.textContaining('from ◎2,500 per event'), findsOneWidget);
    });

    testWidgets('with no price the call to action names none', (tester) async {
      await _pump(
        tester,
        BecomeSponsorCtaBlock(entryPrice: null, onPressed: () {}),
      );

      expect(find.textContaining('◎'), findsNothing);
      expect(find.text('Become a sponsor'), findsOneWidget);
    });
  });
}
