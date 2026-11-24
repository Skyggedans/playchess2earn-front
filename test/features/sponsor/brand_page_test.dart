import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_budget_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_kit_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_members_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_reach_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/brand_page.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/accent_swatch_row.dart';

import 'sponsor_fakes.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  Size surface = const Size(1000, 3000),
  String? focus,
}) async {
  tester.view.physicalSize = surface;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: BrandPage(slug: 'nordwing', focus: focus),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a verified brand sees its budget, reach, kit and team', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        reserved: 300,
        spent: 1200,
        refunded: 100,
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
        minEventBoost: 50,
        maxEventBoost: 25000,
      );

    await _pump(tester, repository);

    expect(find.byType(BrandBudgetBlock), findsOneWidget);
    expect(find.byType(BrandReachBlock), findsOneWidget);
    expect(find.byType(BrandKitBlock), findsOneWidget);
    expect(find.byType(BrandMembersBlock), findsOneWidget);
  });

  testWidgets('the reach card counts from the brand\'s own dashboard', (
    tester,
  ) async {
    // The public page's summary knows about prize pools and nothing else. Page
    // opens, code copies and cost per player only exist on the private
    // endpoint — and only that one answers for a brand still in review.
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
      )
      ..nextDashboard = const BrandDashboard(
        pageOpens: 940,
        perkCopies: 61,
        playersReached: 8420,
        tournamentJoins: 11300,
        tournamentsFunded: 12,
        spent: 24500,
        costPerPlayer: 2.91,
        dailyOpens: [4, 0, 19, 22, 8, 0, 31],
        reasonNoRate: 'Nothing here counts a render.',
      );

    await _pump(tester, repository);

    expect(find.text('8420'), findsOneWidget);
    expect(find.text('11300'), findsOneWidget);
    expect(find.text('940'), findsOneWidget);
    expect(find.text('61'), findsOneWidget);
    // The two figures the e2e test reads back after a visit and a copy.
    expect(
      tester.widget<Text>(find.byKey(E2eKeys.brandReachPageOpens)).data,
      '940',
    );
    expect(
      tester.widget<Text>(find.byKey(E2eKeys.brandReachPerkCopies)).data,
      '61',
    );
    expect(find.text('2.91'), findsOneWidget);

    // The server's own sentence, so the reason and the missing number cannot
    // drift apart.
    expect(find.text('Nothing here counts a render.'), findsOneWidget);
  });

  testWidgets('impressions and the click-through rate sit beside the counts', (
    tester,
  ) async {
    // The design's dashboard: "412k Impressions", "3.1% CTR to brand"
    // (design/sponsor-promo.jsx). Counted by the sponsor beacon (EG-785).
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
      )
      ..nextDashboard = const BrandDashboard(
        pageOpens: 940,
        impressions: 412000,
        clicks: 12772,
        clickThroughRate: 0.031,
      );

    await _pump(tester, repository);

    expect(
      tester.widget<Text>(find.byKey(E2eKeys.brandReachImpressions)).data,
      '412000',
    );
    expect(
      tester.widget<Text>(find.byKey(E2eKeys.brandReachClickThroughRate)).data,
      '3.1%',
    );
    expect(find.text('IMPRESSIONS'), findsOneWidget);
    expect(find.text('CTR TO BRAND'), findsOneWidget);
    // With a rate on the card there is nothing to explain.
    expect(find.text(t.sponsor.brand.reach.noImpressions), findsNothing);
  });

  testWidgets('before the first impression the rate is a dash and the card '
      'says why', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
      )
      ..nextDashboard = const BrandDashboard(
        impressions: 0,
        clicks: 0,
        reasonNoRate: 'Nothing of yours has been shown yet.',
      );

    await _pump(tester, repository);

    expect(
      tester.widget<Text>(find.byKey(E2eKeys.brandReachImpressions)).data,
      '0',
    );
    expect(
      tester.widget<Text>(find.byKey(E2eKeys.brandReachClickThroughRate)).data,
      '—',
    );
    expect(find.text('Nothing of yours has been shown yet.'), findsOneWidget);
  });

  testWidgets('a cost per player nobody can compute is a dash, not a zero', (
    tester,
  ) async {
    // 0.00 reads as "free". The brand has spent nothing yet, which is a
    // different claim entirely.
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
      )
      ..nextDashboard = const BrandDashboard(playersReached: 40);

    await _pump(tester, repository);

    // Cost per player, and the impressions and rate an older server never
    // sends (EG-785).
    expect(find.text('—'), findsNWidgets(3));
  });

  testWidgets('the budget names the human whose balance is carrying it', (
    tester,
  ) async {
    // There is no company pool, and the card must not imply one.
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
      );

    await _pump(tester, repository);

    expect(find.textContaining('m.lindqvist'), findsWidgets);
  });

  testWidgets('a brand nobody is billing says so rather than showing a blank', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(isMoneyEnabled: true);

    await _pump(tester, repository);

    expect(find.text('Nobody is set to be billed yet'), findsOneWidget);
  });

  testWidgets('with brand money switched off the dashboard says so', (
    tester,
  ) async {
    // Otherwise a brand reads a budget card that will never move and concludes
    // the platform is broken.
    await _pump(tester, FakeSponsorRepository());

    expect(find.textContaining('switched off'), findsOneWidget);
  });

  testWidgets('the reach card prints why there is no click-through rate', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());

    // A dashboard with no rate on it — an older server, or nothing shown yet
    // — says why in the client's own words when the server sends none.
    expect(find.text(t.sponsor.brand.reach.noImpressions), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(E2eKeys.brandReachClickThroughRate)).data,
      '—',
    );
  });

  testWidgets('a draft brand is offered review, a verified one its page', (
    tester,
  ) async {
    final draft = FakeSponsorRepository()
      ..nextBrand = brandFixture(status: .draft);

    await _pump(tester, draft);

    expect(find.text('Submit for review'), findsOneWidget);
    expect(find.text('View public page'), findsNothing);
  });

  testWidgets('a verified brand is offered its public page, not review', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());

    expect(find.text('View public page'), findsOneWidget);
    expect(find.text('Submit for review'), findsNothing);
  });

  testWidgets('picking a swatch writes the accent to the brand kit', (
    tester,
  ) async {
    // The kit is the truth every surface paints from, so a pick here is a
    // write, not a preview: the same PUT the edit form sends, carrying only
    // the accent.
    final repository = FakeSponsorRepository();

    await _pump(tester, repository);

    expect(repository.lastEdit, isNull);

    await tester.tap(find.byKey(const ValueKey('#5b6cf0')));
    await tester.pumpAndSettle();

    expect(repository.lastEdit?.accent, '#5b6cf0');
    // Only the accent: a partial edit must not wipe what it did not carry.
    expect(repository.lastEdit?.name, isNull);
    expect(repository.lastEdit?.perkCode, isNull);
  });

  testWidgets('a refused accent write is reported under the swatches', (
    tester,
  ) async {
    // The kit's logo has its own failure line above the accent row; an accent
    // that would not save must say so next to the swatches the user just
    // tapped, not up by the logo.
    final repository = FakeSponsorRepository();

    await _pump(tester, repository);

    repository.failWith = Exception('nope');

    await tester.tap(find.byKey(const ValueKey('#5b6cf0')));
    await tester.pumpAndSettle();

    final message = find.text("Couldn't save that accent. Try again.");

    expect(message, findsOneWidget);
    expect(
      tester.getTopLeft(message).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.byType(AccentSwatchRow)).dy,
      ),
    );
  });

  testWidgets('an analyst sees the kit\'s accent but cannot change it', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(myRole: .analyst);

    await _pump(tester, repository);

    final row = tester.widget<AccentSwatchRow>(find.byType(AccentSwatchRow));

    expect(row.isEnabled, isFalse);
    expect(row.selected, '#c9d645');

    await tester.tap(find.byKey(const ValueKey('#5b6cf0')));
    await tester.pumpAndSettle();

    expect(repository.lastEdit, isNull);
  });

  testWidgets('a suspended brand keeps the link to its page', (tester) async {
    // Its funded events are real and it is named on them; taking the page down
    // would orphan every link on those tournaments.
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(status: .restricted);

    await _pump(tester, repository);

    expect(find.text('View public page'), findsOneWidget);
    expect(find.text('Spending suspended'), findsOneWidget);
  });

  testWidgets('arriving for the team highlights the team block', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository(), focus: 'team');

    expect(
      tester
          .widget<BrandMembersBlock>(find.byType(BrandMembersBlock))
          .isHighlighted,
      isTrue,
    );
  });

  testWidgets('the team block is not highlighted on an ordinary visit', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());

    expect(
      tester
          .widget<BrandMembersBlock>(find.byType(BrandMembersBlock))
          .isHighlighted,
      isFalse,
    );
  });
}
