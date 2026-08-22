import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_budget_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_kit_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_members_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_reach_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/brand_page.dart';

import 'sponsor_fakes.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  Size surface = const Size(1000, 3000),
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
          home: const Scaffold(body: BrandPage(slug: 'nordwing')),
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

    expect(find.textContaining('no impressions figure'), findsOneWidget);
    expect(find.textContaining('CTR'), findsNothing);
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

  testWidgets('a suspended brand keeps the link to its page', (tester) async {
    // Its funded events are real and it is named on them; taking the page down
    // would orphan every link on those tournaments.
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(status: .restricted);

    await _pump(tester, repository);

    expect(find.text('View public page'), findsOneWidget);
    expect(find.text('Spending suspended'), findsOneWidget);
  });
}
