import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/featured_live_block.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../tournaments/tournament_fixtures.dart';
import 'featured_live_fakes.dart';
import 'sponsor_fakes.dart';

const _viewer = User(id: 7, nickname: 'e2eWhite');

Future<void> _pump(
  WidgetTester tester,
  FakeTournamentsRepository tournaments, {
  User? viewer = _viewer,
  bool hasLive = true,
  bool reduceMotion = true,
}) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: FeaturedLiveBlock(
            slug: 'nordwing',
            accent: '#c9d645',
            live: hasLive
                ? [
                    sponsorEventFixture(
                      name: 'Scandinavian Defence Rapid',
                      pool: 2500,
                      players: 312,
                      winnerNickname: null,
                      endsAt: DateTime.now().add(const Duration(minutes: 40)),
                    ),
                  ]
                : const [],
          ),
        ),
      ),
      GoRoute(
        path: '/tournament/:id',
        builder: (context, state) =>
            Text('tournament:${state.pathParameters['id']}'),
      ),
      GoRoute(
        path: '/signin',
        builder: (context, state) =>
            Text('signin:${state.uri.queryParameters['from']}'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => viewer),
        ...featuredTournamentOverrides(tournaments, ['tourney000001']),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
        ),
      ),
    ),
  );

  // Not `pumpAndSettle`: the live dot pulses for as long as the card is up.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('no live row draws nothing at all', (tester) async {
    await _pump(tester, FakeTournamentsRepository(), hasLive: false);

    expect(find.byKey(E2eKeys.sponsorFeaturedLive), findsNothing);
    expect(find.text('LIVE NOW'), findsNothing);
  });

  testWidgets('the first live row is featured with its pool and its facts', (
    tester,
  ) async {
    await _pump(tester, FakeTournamentsRepository());

    expect(find.byKey(E2eKeys.sponsorFeaturedLive), findsOneWidget);
    expect(find.text('LIVE NOW'), findsOneWidget);
    expect(find.text('Scandinavian Defence Rapid'), findsOneWidget);
    expect(find.text('2,500'), findsOneWidget);
    expect(find.text('3+0 · ends in 40 min · 312 players'), findsOneWidget);
  });

  testWidgets('Watch opens the arena', (tester) async {
    await _pump(tester, FakeTournamentsRepository());
    await tester.tap(find.byKey(E2eKeys.sponsorFeaturedWatch));
    await tester.pumpAndSettle();

    expect(find.text('tournament:tourney000001'), findsOneWidget);
  });

  testWidgets('Join now joins the arena and then the button goes', (
    tester,
  ) async {
    final tournaments = FakeTournamentsRepository();

    await _pump(tester, tournaments);
    await tester.tap(find.byKey(E2eKeys.sponsorFeaturedJoin));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(tournaments.joinCalls, ['tourney000001']);
    expect(find.byKey(E2eKeys.sponsorFeaturedJoin), findsNothing);
    expect(find.byKey(E2eKeys.sponsorFeaturedWatch), findsOneWidget);
  });

  testWidgets('a viewer who has already joined is not offered Join now', (
    tester,
  ) async {
    final tournaments = FakeTournamentsRepository(
      tournament: tournamentFixture(me: meFixture()),
    );

    await _pump(tester, tournaments);

    expect(find.byKey(E2eKeys.sponsorFeaturedJoin), findsNothing);
    expect(find.byKey(E2eKeys.sponsorFeaturedWatch), findsOneWidget);
  });

  testWidgets('an arena that no longer admits late entrants has no Join now', (
    tester,
  ) async {
    final tournaments = FakeTournamentsRepository(
      tournament: tournamentFixture(status: .finishing),
    );

    await _pump(tester, tournaments);

    expect(find.byKey(E2eKeys.sponsorFeaturedJoin), findsNothing);
  });

  testWidgets('a guest\'s Join now goes to sign-in and comes back here', (
    tester,
  ) async {
    final tournaments = FakeTournamentsRepository();

    await _pump(tester, tournaments, viewer: null);
    await tester.tap(find.byKey(E2eKeys.sponsorFeaturedJoin));
    await tester.pumpAndSettle();

    expect(find.text('signin:/sponsor/nordwing'), findsOneWidget);
    expect(tournaments.joinCalls, isEmpty);
  });

  testWidgets('the live dot pulses', (tester) async {
    await _pump(tester, FakeTournamentsRepository(), reduceMotion: false);

    expect(_pulse(), findsOneWidget);
  });

  testWidgets('the live dot stands still under reduced motion', (tester) async {
    await _pump(tester, FakeTournamentsRepository());

    expect(_pulse(), findsNothing);
    expect(find.text('LIVE NOW'), findsOneWidget);
  });
}

Finder _pulse() => find.descendant(
  of: find.byKey(E2eKeys.sponsorFeaturedLive),
  matching: find.byType(FadeTransition),
);
