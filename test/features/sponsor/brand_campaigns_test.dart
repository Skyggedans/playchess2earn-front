import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_campaigns_block.dart';

import 'sponsor_fakes.dart';

/// The brand's campaigns, as an index.
///
/// Summaries and a way in, nothing else: Launch and Close moved to the
/// campaign's own screen, where a refusal can name the tournament holding it
/// up. What this block still owes is an honest row and a working link.
void main() {
  testWidgets('every campaign shows its four figures and its status', (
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
          takesEvents: true,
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

    // Only a running campaign advertises what it has left to commit.
    expect(find.textContaining('3,500 left to commit'), findsOneWidget);

    // The money-moving buttons live on the campaign's own screen now.
    expect(find.text('Launch'), findsNothing);
    expect(find.text('Close'), findsNothing);
  });

  testWidgets('a row opens that campaign', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextCampaigns = const [
        SponsorCampaign(id: 7, name: 'Spring arenas', status: .draft),
      ];

    final router = await _pump(tester, repository);

    await tester.tap(find.text('Spring arenas'));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/brand/nordwing/campaigns/7',
    );
  });

  testWidgets('a role that cannot spend is offered no way to start one', (
    tester,
  ) async {
    // The server refuses it; offering the button would walk an analyst into
    // that refusal for no reason.
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(myRole: .analyst)
      ..nextCampaigns = const [
        SponsorCampaign(id: 1, name: 'Spring arenas', status: .draft),
      ];

    await _pump(tester, repository);

    expect(find.text('Spring arenas'), findsOneWidget);
    expect(find.text('New campaign'), findsNothing);
  });

  testWidgets('a brand with no campaigns says so and stays usable', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());

    expect(find.textContaining('No campaigns yet'), findsOneWidget);
    expect(find.text('New campaign'), findsOneWidget);
  });
}

Future<GoRouter> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final brand = repository.nextBrand ?? brandFixture();

  // A real router, because the block's whole job is now to navigate. The
  // destination is a stub: what is under test is where the tap goes.
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SingleChildScrollView(child: BrandCampaignsBlock(brand: brand)),
        ),
      ),
      GoRoute(
        path: '/brand/:slug/campaigns/:campaignId',
        builder: (_, _) => const Scaffold(body: Text('the campaign')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return router;
}
