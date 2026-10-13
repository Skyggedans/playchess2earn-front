import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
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
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith((ref) async => null),
      ],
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

  testWidgets('an unknown brand gets the app\'s not-found page', (
    tester,
  ) async {
    // A missing slug and a brand that is not public both answer 404 — the
    // server will not say which — so either is "there is no such page".
    final repository = FakeSponsorRepository()..failWith = _notFound();

    await _pump(tester, repository);

    expect(find.byType(NotFoundPage), findsOneWidget);
    expect(find.byType(BrandHeroBlock), findsNothing);
  });

  testWidgets('a failed load is not passed off as a missing brand', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..failWith = DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: 'offline',
      );

    await _pump(tester, repository);

    expect(find.text('Could not load this sponsor page.'), findsOneWidget);
    expect(find.byType(NotFoundPage), findsNothing);
    expect(find.text('No such sponsor'), findsNothing);
  });

  testWidgets('a retry after a failed load draws the page', (tester) async {
    final repository = FakeSponsorRepository()..failWith = Exception('500');

    await _pump(tester, repository);

    repository.failWith = null;

    await tester.tap(
      find.descendant(
        of: find.byType(PfError),
        matching: find.text('Try again'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BrandHeroBlock), findsOneWidget);
    expect(find.byType(PfError), findsNothing);
  });

  testWidgets('opening the page counts one open of that brand', (tester) async {
    final repository = FakeSponsorRepository();

    await _pump(tester, repository);
    await tester.pump(const Duration(seconds: 1));

    expect(repository.pageOpenCalls, ['nordwing']);
  });

  testWidgets('a page that never loaded counts no open', (tester) async {
    final repository = FakeSponsorRepository()..failWith = _notFound();

    await _pump(tester, repository);

    expect(repository.pageOpenCalls, isEmpty);
  });

  testWidgets('copying the promo code counts one copy of that brand', (
    tester,
  ) async {
    final clipboard = <String>[];

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }

        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final repository = FakeSponsorRepository();

    await _pump(tester, repository);
    await tester.tap(find.byKey(E2eKeys.sponsorPerkCode));
    await tester.pumpAndSettle();

    expect(clipboard, ['NW-CHESS15']);
    expect(repository.perkCopyCalls, ['nordwing']);
  });

  testWidgets('a clipboard the browser refuses neither crashes nor counts', (
    tester,
  ) async {
    // A browser without clipboard permission answers copy_fail. The code is
    // still on screen in plain text; the card must not claim it was copied,
    // and the brand must not be told about a copy that never happened.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'copy_fail');
        }

        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final repository = FakeSponsorRepository();

    await _pump(tester, repository);
    await tester.tap(find.byKey(E2eKeys.sponsorPerkCode));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Copy code'), findsOneWidget);
    expect(find.text('Copied'), findsNothing);
    expect(repository.perkCopyCalls, isEmpty);
  });

  testWidgets('a page with a live row reads itself again after a minute', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextPage = _withLiveRow();

    await _pump(tester, repository);

    expect(repository.pageCalls, hasLength(1));

    await tester.pump(const Duration(seconds: 60));
    await tester.pump(const Duration(milliseconds: 16));

    expect(repository.pageCalls, hasLength(2));
    // A refresh is not a fresh visit.
    expect(repository.pageOpenCalls, ['nordwing']);
  });

  testWidgets('a page with nothing live never reads itself again', (
    tester,
  ) async {
    final repository = FakeSponsorRepository();

    await _pump(tester, repository);
    await tester.pump(const Duration(minutes: 3));
    await tester.pump(const Duration(milliseconds: 16));

    expect(repository.pageCalls, hasLength(1));
  });

  testWidgets('a refresh that fails keeps the page on screen', (tester) async {
    final repository = FakeSponsorRepository()..nextPage = _withLiveRow();

    await _pump(tester, repository);

    repository.failWith = Exception('offline');

    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();

    expect(find.byType(BrandHeroBlock), findsOneWidget);
    expect(find.text('Could not load this sponsor page.'), findsNothing);
  });

  testWidgets('the numbers and labels read as the design writes them', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());

    expect(find.text('24,500'), findsOneWidget);
    expect(find.text('8,420'), findsOneWidget);
    expect(find.text('BIGGEST PRIZE FUND'), findsOneWidget);
    expect(find.text('Verified sponsor ✓'), findsOneWidget);
  });

  testWidgets('the hero and the call to action quote the server\'s price', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextPackages = sponsorPackagesFixture();

    await _pump(tester, repository);

    expect(find.text('From ◎500 per event'), findsOneWidget);
    expect(find.textContaining('from ◎500 per event'), findsOneWidget);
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

DioException _notFound() {
  final request = RequestOptions(path: '/sponsors/nordwing');

  return DioException.badResponse(
    statusCode: 404,
    requestOptions: request,
    response: Response(requestOptions: request, statusCode: 404),
  );
}

SponsorProfile _withLiveRow() => sponsorProfileFixture(
  live: [
    sponsorEventFixture(
      id: 'live1',
      name: 'Scandinavian Defence Rapid',
      winnerNickname: null,
    ),
  ],
);
