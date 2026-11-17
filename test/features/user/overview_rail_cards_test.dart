import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/integration/providers.dart';
import 'package:playchess2earn/src/features/user/application/trophies_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_sponsor.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/medal.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/overview_rail.dart';

import 'trophy_fixtures.dart';

const _userId = 7;

const _nordwing = BrandSummary(
  id: 3,
  slug: 'nordwing',
  name: 'Nordwing',
  status: .verified,
  myRole: .owner,
  canSpend: true,
);

const _wingedSponsor = UserSponsor(
  id: 9,
  slug: 'winged',
  name: 'Winged',
  accent: '#c9d645',
  isVerified: true,
);

/// A rail card at its real 320 px, behind a router so its links are
/// observable rather than merely present.
///
/// The scope is built by the caller: Riverpod 3 does not export the type of an
/// override list, so it cannot be assembled from parts here — the same reason
/// `test/support/pump_at.dart` takes a builder.
Future<void> _pump(
  WidgetTester tester,
  Widget card, {
  required Widget Function(Widget child) scope,
  List<String>? visited,
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: SingleChildScrollView(child: SizedBox(width: 320, child: card)),
        ),
      ),
      GoRoute(
        path: '/sponsors',
        builder: (context, state) {
          visited?.add(state.uri.path);

          return const Scaffold(body: Text('catalog'));
        },
      ),
      GoRoute(
        path: '/sponsor/:slug',
        builder: (context, state) {
          visited?.add(state.uri.path);

          return const Scaffold(body: Text('brand page'));
        },
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    scope(
      TranslationProvider(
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
}

void main() {
  final t = AppLocale.en.buildSync().user.profile;

  group('the trophy showcase', () {
    /// The showcase was written and then left private to the Trophies tab, so
    /// the Overview rail the mockup draws it in had no trophies on it at all.
    testWidgets('must show the cabinet and open the tab', (tester) async {
      var isOpened = false;

      await _pump(
        tester,
        TrophiesShowcaseCard(userId: _userId, onSeeAll: () => isOpened = true),
        scope: (child) => ProviderScope(
          overrides: [
            trophiesProvider(
              _userId,
            ).overrideWith((ref) async => trophyCatalogFixture),
          ],
          child: child,
        ),
      );

      // The cabinet is the four highest-XP trophies — the number the copy
      // itself promises.
      expect(find.byType(Medal), findsNWidgets(4));

      await tester.tap(find.text(t.actions.seeAll));
      await tester.pumpAndSettle();

      expect(isOpened, isTrue);
    });

    testWidgets('an empty cabinet says so rather than drawing nothing', (
      tester,
    ) async {
      await _pump(
        tester,
        TrophiesShowcaseCard(userId: _userId, onSeeAll: () {}),
        scope: (child) => ProviderScope(
          overrides: [
            trophiesProvider(_userId).overrideWith((ref) async => const []),
          ],
          child: child,
        ),
      );

      expect(find.byType(Medal), findsNothing);
      expect(find.text(t.trophies.showcaseEmpty), findsOneWidget);
    });
  });

  group('the sponsor card', () {
    testWidgets('a brand of one\'s own is named and leads to its page', (
      tester,
    ) async {
      final visited = <String>[];

      await _pump(
        tester,
        const SponsorCard(isOwn: true),
        scope: (child) => ProviderScope(
          overrides: [
            myBrandsProvider.overrideWith((ref) async => const [_nordwing]),
          ],
          child: child,
        ),
        visited: visited,
      );

      expect(find.text('Nordwing'), findsOneWidget);

      await tester.tap(find.text(t.overview.sponsorPage));
      await tester.pumpAndSettle();

      expect(visited, ['/sponsor/nordwing']);
    });

    testWidgets('no brand of one\'s own is an invitation to start', (
      tester,
    ) async {
      final visited = <String>[];

      await _pump(
        tester,
        const SponsorCard(isOwn: true),
        scope: (child) => ProviderScope(
          overrides: [myBrandsProvider.overrideWith((ref) async => const [])],
          child: child,
        ),
        visited: visited,
      );

      expect(find.text(t.overview.becomeSponsorTitle), findsOneWidget);

      await tester.tap(find.text(t.overview.becomeSponsorCta));
      await tester.pumpAndSettle();

      expect(visited, ['/sponsors']);
    });

    /// A visitor reads the brand off the profile's own payload (EG-756): the
    /// viewer's brands say nothing about whom the profile's player acts for.
    testWidgets('a visitor to a sponsor\'s profile is shown the brand they act '
        'for, verified, leading to its page', (tester) async {
      final visited = <String>[];

      await _pump(
        tester,
        const SponsorCard(isOwn: false, sponsor: _wingedSponsor),
        scope: (child) => ProviderScope(
          overrides: [
            myBrandsProvider.overrideWith((ref) async => const [_nordwing]),
          ],
          child: child,
        ),
        visited: visited,
      );

      expect(find.text(t.overview.sponsorTitle), findsOneWidget);
      expect(find.text('Winged'), findsOneWidget);
      expect(find.text(t.overview.sponsorVerified), findsOneWidget);
      expect(find.text('Nordwing'), findsNothing);
      expect(find.text(t.overview.becomeSponsorTitle), findsNothing);

      await tester.tap(find.text(t.overview.sponsorPage));
      await tester.pumpAndSettle();

      expect(visited, ['/sponsor/winged']);
    });

    testWidgets('a restricted brand is named without the verified mark', (
      tester,
    ) async {
      await _pump(
        tester,
        SponsorCard(
          isOwn: false,
          sponsor: _wingedSponsor.copyWith(isVerified: false),
        ),
        scope: (child) => ProviderScope(child: child),
      );

      expect(find.text('Winged'), findsOneWidget);
      expect(find.text(t.overview.sponsorVerified), findsNothing);
    });

    /// The mockup draws no card for a profile with no active sponsorship, and
    /// a server from before EG-756 sends no sponsor at all — so a visitor is
    /// shown nothing rather than an empty, guessed or "become a sponsor" card.
    testWidgets('a visitor to an unsponsored profile is shown nothing at all', (
      tester,
    ) async {
      await _pump(
        tester,
        const SponsorCard(isOwn: false),
        scope: (child) => ProviderScope(
          overrides: [
            myBrandsProvider.overrideWith((ref) async => const [_nordwing]),
          ],
          child: child,
        ),
      );

      expect(find.text(t.overview.sponsorTitle), findsNothing);
      expect(find.text('Nordwing'), findsNothing);
      expect(find.text(t.overview.becomeSponsorTitle), findsNothing);
    });
  });
}
