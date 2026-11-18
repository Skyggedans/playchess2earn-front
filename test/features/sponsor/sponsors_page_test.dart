import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/placements_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/sponsors_page.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

import '../../support/pump_at.dart';
import 'sponsor_fakes.dart';

/// The nine ids the fixture sends, in the server's order.
const _placementIds = [
  'tournamentBranding',
  'tournamentSidebar',
  'sponsorPage',
  'promoCodes',
  'winnerBadge',
  'boardWatermark',
  'puzzle',
  'broadcast',
  'dashboard',
];

Finder _tile(String id) => find.byKey(ValueKey('placement-$id'));

/// A repository with every public section populated.
///
/// The listing's `logoUrl` stays null: `BrandLogo` would reach for the network.
FakeSponsorRepository _repository() => FakeSponsorRepository()
  ..nextPackages = sponsorPackagesFixture()
  ..nextPlacements = sponsorPlacementsFixture()
  ..nextDirectory = const [
    SponsorListing(
      slug: 'kestrel',
      name: 'Kestrel Air',
      categoryLabel: 'Airline',
    ),
  ];

/// Pumps the page at a **window** width, scaled the way the app is.
///
/// The repository is the only thing stubbed: the real use cases, the real
/// providers and the real page all still run. The scope does not retry a
/// failed provider, or the error branch would resolve before it could be
/// looked at.
Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  double width = 1440,
}) async {
  await pumpAtWidth(
    tester,
    width,
    const SponsorsPage(),
    height: 4000,
    settle: const Duration(milliseconds: 200),
    scope: (shell) => ProviderScope(
      retry: (_, _) => null,
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: shell,
    ),
  );

  await tester.pumpAndSettle();
}

/// Pumps the page behind a real [GoRouter], for the tests about where its
/// buttons lead. `/sponsors` is the page; the destinations are markers, so a
/// test can tell arrival apart from the page merely re-rendering.
///
/// Wrapped the way [pumpAtWidth] wraps — theme, locale, [GlobalUiScale] — so
/// the page lays out under the same width the app would hand it.
Future<GoRouter> _pumpRouted(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(1440, 4000);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/sponsors',
    routes: [
      GoRoute(
        path: '/sponsors',
        builder: (_, _) => const Scaffold(body: SponsorsPage()),
      ),
      GoRoute(
        path: '/brand',
        builder: (_, _) => const Scaffold(body: Text('brands')),
      ),
      GoRoute(
        path: '/sponsor/:slug',
        builder: (_, state) =>
            Scaffold(body: Text('sponsor-${state.pathParameters['slug']}')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          builder: (context, shell) => GlobalUiScale(child: shell),
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return router;
}

void main() {
  testWidgets('the page renders the tiers, every placement and the directory', (
    tester,
  ) async {
    await _pump(tester, _repository());

    expect(find.text('Event Sponsor'), findsOneWidget);
    // Both the event and the series tier are sold self-serve, from the data.
    expect(find.text('Start now'), findsNWidgets(2));

    for (final id in _placementIds) {
      expect(_tile(id), findsOneWidget, reason: id);
    }

    expect(find.text('NW-CHESS15'), findsOneWidget);
    expect(find.text('CODES COPIED'), findsOneWidget);
    // Nothing on the platform counts a render, so the pitch must not promise
    // a figure the dashboard cannot show.
    expect(find.textContaining('Impressions'), findsNothing);
    expect(find.textContaining('CTR'), findsNothing);
    expect(find.text('Kestrel Air'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the chip says planned, the highlight word, or live', (
    tester,
  ) async {
    await _pump(tester, _repository());

    expect(find.text('live'), findsNWidgets(4));
    expect(find.text('planned'), findsNWidgets(3));
    expect(find.text('trackable'), findsOneWidget);
    expect(find.text('self-serve'), findsOneWidget);
  });

  testWidgets(
    'the winner badge is a live placement drawn with the profile badge itself',
    (tester) async {
      await _pump(tester, _repository());

      final tile = _tile('winnerBadge');

      expect(
        find.descendant(of: tile, matching: find.text('live')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.byType(WinnerBadge)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text("Nordwing Champion '26")),
        findsOneWidget,
      );
      expect(
        tester
            .getSize(
              find.descendant(of: tile, matching: find.byType(WinnerBadge)),
            )
            .height,
        greaterThan(16),
      );
    },
  );

  testWidgets('a placement id this build has no picture for is skipped', (
    tester,
  ) async {
    final repository = _repository()
      ..nextPlacements = [
        ...sponsorPlacementsFixture(),
        const SponsorPlacement(id: 'hologram', isLive: true),
      ];

    await _pump(tester, repository);

    expect(_tile('hologram'), findsNothing);

    for (final id in _placementIds) {
      expect(_tile(id), findsOneWidget, reason: id);
    }

    expect(find.text('live'), findsNWidgets(4));
  });

  testWidgets(
    'the dashboard spans the row and the other tiles take a third of it',
    (tester) async {
      await _pump(tester, _repository());

      final blockWidth = tester.getSize(find.byType(PlacementsBlock)).width;

      expect(tester.getSize(_tile('dashboard')).width, blockWidth);
      expect(
        tester.getSize(_tile('tournamentBranding')).width,
        closeTo((blockWidth - 32) / 3, 0.5),
      );
      expect(
        tester.getTopLeft(_tile('tournamentSidebar')).dy,
        tester.getTopLeft(_tile('tournamentBranding')).dy,
      );
      expect(
        tester.getTopLeft(_tile('dashboard')).dy,
        greaterThan(tester.getTopLeft(_tile('broadcast')).dy),
      );
    },
  );

  testWidgets('on a phone every placement takes the column', (tester) async {
    await _pump(tester, _repository(), width: 390);

    final blockWidth = tester.getSize(find.byType(PlacementsBlock)).width;

    expect(tester.getSize(_tile('tournamentBranding')).width, blockWidth);
    expect(tester.getSize(_tile('dashboard')).width, blockWidth);
    expect(
      tester.getTopLeft(_tile('tournamentSidebar')).dx,
      tester.getTopLeft(_tile('tournamentBranding')).dx,
    );
    expect(
      tester.getTopLeft(_tile('tournamentSidebar')).dy,
      greaterThan(tester.getTopLeft(_tile('tournamentBranding')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the five steps sit under the tiers and say what self-serve means',
    (tester) async {
      await _pump(tester, _repository());

      expect(find.text('Pick a package'), findsOneWidget);
      expect(find.text('Pick or launch events'), findsOneWidget);
      expect(
        find.text('The tournament wizard, with your brand on it'),
        findsOneWidget,
      );
      expect(find.text('Go live & track'), findsOneWidget);
      expect(find.text('Page opens, joins, code copies'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNWidgets(4));
      expect(find.text('Register a brand'), findsOneWidget);
      expect(
        find.text(
          'Registering is free — you fund an event only when you launch one.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Impressions'), findsNothing);
      // Under the tier cards, above the placement board.
      expect(
        tester.getTopLeft(find.text('Pick a package')).dy,
        greaterThan(tester.getBottomLeft(find.text('Start now').first).dy),
      );
      expect(
        tester.getTopLeft(find.text('Brand placements')).dy,
        greaterThan(tester.getBottomLeft(find.text('Register a brand')).dy),
      );
    },
  );

  testWidgets('on a phone the steps stack and lose their arrows', (
    tester,
  ) async {
    await _pump(tester, _repository(), width: 390);

    expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    expect(find.text('Pick a package'), findsOneWidget);
  });

  testWidgets(
    'the steps and the register button survive a failed request for the tiers',
    (tester) async {
      final repository = _repository()..failWith = Exception('offline');

      await _pump(tester, repository);

      expect(find.text('Try again'), findsNWidgets(4));
      expect(find.text('Register a brand'), findsOneWidget);
      expect(find.text('Pick a package'), findsOneWidget);
    },
  );

  testWidgets('each section shows a spinner while it loads', (tester) async {
    await pumpAtWidth(
      tester,
      1440,
      const SponsorsPage(),
      height: 4000,
      scope: (shell) => ProviderScope(
        overrides: [
          sponsorPackagesProvider.overrideWith(
            (ref) => Completer<List<SponsorPackage>>().future,
          ),
          sponsorPlacementsProvider.overrideWith(
            (ref) => Completer<List<SponsorPlacement>>().future,
          ),
          sponsorDirectoryProvider.overrideWith(
            (ref) => Completer<List<SponsorListing>>().future,
          ),
          missionCatalogProvider.overrideWith(
            (ref) => Completer<List<MissionTemplateOption>>().future,
          ),
        ],
        child: shell,
      ),
    );

    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNWidgets(4));
  });

  testWidgets('a failed load says so in every section and offers a retry', (
    tester,
  ) async {
    final repository = _repository()..failWith = Exception('offline');

    await _pump(tester, repository);

    expect(
      find.text('Could not load the partnership packages.'),
      findsOneWidget,
    );
    expect(find.text('Could not load the placements.'), findsOneWidget);
    expect(find.text('Could not load the sponsor directory.'), findsOneWidget);
    expect(find.text('Try again'), findsNWidgets(4));
    expect(repository.packagesCalls, 1);
    expect(repository.placementsCalls, 1);
    expect(repository.directoryCalls, 1);
  });

  testWidgets(
    'retry re-asks the server and recovers only the section that was retried',
    (tester) async {
      final repository = _repository()..failWith = Exception('offline');

      await _pump(tester, repository);

      repository.failWith = null;

      // The packages come first on the page, so theirs is the first button.
      final retry = find.text('Try again').first;

      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();

      expect(repository.packagesCalls, 2);
      expect(repository.placementsCalls, 1);
      expect(repository.directoryCalls, 1);
      expect(find.text('Start now'), findsNWidgets(2));
      expect(find.text('Try again'), findsNWidgets(3));
    },
  );

  testWidgets('Start now carries the chosen package to the brand workspace', (
    tester,
  ) async {
    final router = await _pumpRouted(tester, _repository());
    final start = find.byKey(E2eKeys.packageStart('series'));

    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();

    final uri = router.routerDelegate.currentConfiguration.uri;

    expect(uri.path, '/brand');
    expect(uri.queryParameters, {'package': 'series'});
    expect(find.text('brands'), findsOneWidget);
  });

  testWidgets('every self-serve tier has a Start now keyed by its id', (
    tester,
  ) async {
    await _pump(tester, _repository());

    expect(find.byKey(E2eKeys.packageStart('event')), findsOneWidget);
    expect(find.byKey(E2eKeys.packageStart('series')), findsOneWidget);
    expect(find.byKey(E2eKeys.packageStart('title')), findsNothing);
  });

  testWidgets('Register a brand goes to the brand workspace', (tester) async {
    final router = await _pumpRouted(tester, _repository());
    final register = find.text('Register a brand');

    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();

    final uri = router.routerDelegate.currentConfiguration.uri;

    expect(uri.path, '/brand');
    // Registering is not choosing a package: no query rides along.
    expect(uri.queryParameters, isEmpty);
    expect(find.text('brands'), findsOneWidget);
  });

  testWidgets("a directory entry opens the brand's page", (tester) async {
    final router = await _pumpRouted(tester, _repository());
    final entry = find.text('Kestrel Air');

    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/sponsor/kestrel',
    );
    expect(find.text('sponsor-kestrel'), findsOneWidget);
  });
}
