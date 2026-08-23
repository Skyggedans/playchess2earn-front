import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_campaigns_block.dart';

import 'sponsor_fakes.dart';

/// The brand's campaigns, and the two decisions it can still take about each.
///
/// The rules worth pinning are the ones that decide whether money moves: a
/// draft can be launched and edited, a live one can only be closed, and a role
/// that may not commit the brand's money is offered neither.
void main() {
  testWidgets('a draft can be launched or edited; a live one only closed', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextCampaigns = const [
        SponsorCampaign(
          id: 1,
          name: 'Spring arenas',
          status: .draft,
          prizeBoostBudget: 20000,
          remainingBudget: 20000,
        ),
        SponsorCampaign(
          id: 2,
          name: 'Winter series',
          status: .live,
          prizeBoostBudget: 5000,
          committedBoost: 1500,
          remainingBudget: 3500,
        ),
      ];

    await _pump(tester, repository);

    expect(find.text('Spring arenas'), findsOneWidget);
    expect(find.text('Winter series'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);

    // One launch button and one edit button — the draft's. The live campaign
    // is past both.
    expect(find.text('Launch'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Close'), findsNWidgets(2));

    // Only a running campaign advertises what it has left to commit.
    expect(find.textContaining('3500 left to commit'), findsOneWidget);
  });

  testWidgets('launching goes to the server and the list is re-read', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextCampaigns = const [
        SponsorCampaign(
          id: 1,
          name: 'Spring arenas',
          status: .draft,
          prizeBoostBudget: 20000,
          remainingBudget: 20000,
        ),
      ];

    await _pump(tester, repository);

    await tester.tap(find.text('Launch'));
    await tester.pumpAndSettle();

    expect(repository.launched, [1]);

    // Re-read, not patched in place: the server decides what a launched
    // campaign looks like, including whose balance is now carrying the fee.
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Launch'), findsNothing);
  });

  testWidgets('a role that cannot spend is offered no buttons at all', (
    tester,
  ) async {
    // The server refuses these; offering them would walk an analyst into that
    // refusal for no reason.
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(myRole: .analyst)
      ..nextCampaigns = const [
        SponsorCampaign(id: 1, name: 'Spring arenas', status: .draft),
      ];

    await _pump(tester, repository);

    expect(find.text('Spring arenas'), findsOneWidget);
    expect(find.text('New campaign'), findsNothing);
    expect(find.text('Launch'), findsNothing);
    expect(find.text('Close'), findsNothing);
  });

  testWidgets('a brand with no campaigns says so and stays usable', (
    tester,
  ) async {
    final repository = FakeSponsorRepository();

    await _pump(tester, repository);

    expect(find.textContaining('No campaigns yet'), findsOneWidget);
    expect(find.text('New campaign'), findsOneWidget);
  });

  testWidgets('a closed campaign is past every decision', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextCampaigns = const [
        SponsorCampaign(id: 1, name: 'Spring arenas', status: .completed),
      ];

    await _pump(tester, repository);

    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Close'), findsNothing);
    expect(find.text('Launch'), findsNothing);
  });
}

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(1000, 1600);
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
            body: SingleChildScrollView(
              child: BrandCampaignsBlock(
                brand: repository.nextBrand ?? brandFixture(),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
