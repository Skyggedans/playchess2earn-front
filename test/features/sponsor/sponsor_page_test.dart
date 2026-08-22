import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_company_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_events_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_hero_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_perk_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_person_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_stats_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/sponsor_page.dart';

import 'sponsor_fakes.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  Size surface = const Size(1400, 3400),
}) async {
  tester.view.physicalSize = surface;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      // The repository is the only thing stubbed: the real use cases, the real
      // providers and the real page all still run.
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: SponsorPage(slug: 'nordwing')),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a verified brand gets the hero, the numbers and every card', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());

    expect(find.byType(BrandHeroBlock), findsOneWidget);
    expect(find.byType(BrandStatsBlock), findsOneWidget);
    expect(find.byType(BrandEventsBlock), findsOneWidget);
    expect(find.byType(BrandCompanyBlock), findsOneWidget);
    expect(find.byType(BrandPersonBlock), findsOneWidget);
    expect(find.byType(BrandPerkBlock), findsOneWidget);
    expect(find.text('NORDWING'), findsOneWidget);
  });

  testWidgets('the page asks for the slug it was routed with', (tester) async {
    final repository = FakeSponsorRepository();

    await _pump(tester, repository);

    expect(repository.pageCalls, ['nordwing']);
  });

  testWidgets(
    'a brand with no perk draws no perk card rather than an empty one',
    (tester) async {
      final repository = FakeSponsorRepository()
        ..nextPage = sponsorProfileFixture(perk: null);

      await _pump(tester, repository);

      expect(find.byType(BrandPerkBlock), findsNothing);
      expect(find.byType(BrandCompanyBlock), findsOneWidget);
    },
  );

  testWidgets('a brand nobody is billing yet still renders', (tester) async {
    // The state a freshly verified brand is in. It must not be a blank screen.
    final repository = FakeSponsorRepository()
      ..nextPage = sponsorProfileFixture(person: null);

    await _pump(tester, repository);

    expect(find.byType(BrandPersonBlock), findsNothing);
    expect(find.byType(BrandHeroBlock), findsOneWidget);
  });

  testWidgets(
    'a brand that has funded nothing says so instead of showing an empty list',
    (tester) async {
      final repository = FakeSponsorRepository()
        ..nextPage = sponsorProfileFixture(past: const []);

      await _pump(tester, repository);

      expect(find.byType(BrandEventsBlock), findsOneWidget);
      expect(find.text('No tournaments yet.'), findsOneWidget);
    },
  );

  testWidgets('a live event is grouped apart from a finished one', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextPage = sponsorProfileFixture(
        live: [
          sponsorEventFixture(
            id: 'live1',
            name: 'Scandinavian Defence Rapid',
            winnerNickname: null,
          ),
        ],
      );

    await _pump(tester, repository);

    expect(find.text('Scandinavian Defence Rapid'), findsOneWidget);
    expect(find.text('Nordwing Weekly Arena #11'), findsOneWidget);
    expect(find.text('● LIVE'), findsOneWidget);
  });

  testWidgets('an unknown brand gets a message, not a spinner forever', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..failWith = Exception('404');

    await _pump(tester, repository);

    expect(find.text('No such sponsor'), findsOneWidget);
    expect(find.byType(BrandHeroBlock), findsNothing);
  });

  testWidgets('the page still lays out on a phone', (tester) async {
    await _pump(
      tester,
      FakeSponsorRepository(),
      surface: const Size(420, 3600),
    );

    expect(find.byType(BrandHeroBlock), findsOneWidget);
    expect(find.byType(BrandStatsBlock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
