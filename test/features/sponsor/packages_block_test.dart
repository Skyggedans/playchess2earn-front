import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/packages_block.dart';

import 'sponsor_fakes.dart';

/// The tiers on /sponsors. Which of them can be bought is the server's word,
/// and what a tier hands back to the page is its id.
void main() {
  Future<void> pump(
    WidgetTester tester, {
    required void Function(SponsorPackage tier) onStart,
  }) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PackagesBlock(
                packages: sponsorPackagesFixture(),
                onStart: onStart,
                onTalk: () {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('Start now hands over the tier it sits on', (tester) async {
    final started = <String>[];

    await pump(tester, onStart: (tier) => started.add(tier.id));

    await tester.tap(find.byKey(E2eKeys.packageStart('series')));
    await tester.tap(find.byKey(E2eKeys.packageStart('event')));

    expect(started, ['series', 'event']);
  });

  testWidgets('Series is sold self-serve because the data says so', (
    tester,
  ) async {
    await pump(tester, onStart: (_) {});

    expect(find.text('Start now'), findsNWidgets(2));
    expect(find.text('Talk to us'), findsOneWidget);
    expect(find.byKey(E2eKeys.packageStart('title')), findsNothing);

    final series = sponsorPackagesFixture()[1];

    expect(series.isSelfServe, isTrue);
    expect(series.minBudget, 2500);
    expect(series.periodDays, 30);
  });
}
