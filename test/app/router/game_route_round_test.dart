import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/quiet_coach.dart';

const _gameId = 'g1';

/// The game feed without a socket behind it: [_frames] are what the server
/// would have sent.
class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._frames);

  final Stream<GameState> _frames;

  @override
  Stream<GameState> build(String gameId) => _frames;
}

/// No engine analysis, and a note of every round it was asked for — so a
/// page that showed the last round for a frame before the linked one is
/// caught, not just a page that ends up on the wrong one.
class _RecordingAnalysisFeed extends GameAnalysisFeed {
  _RecordingAnalysisFeed(this._asked);

  final Set<int> _asked;

  @override
  Stream<GameAnalysis> build(String gameId, int round) {
    _asked.add(round);

    return const Stream.empty();
  }
}

/// No REST snapshot, no STOMP.
class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience());
}

/// A staked match on its [round] — the third unless said otherwise — over or
/// still being played.
GameState _match(GameStatus status, {int round = 3}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  status: status,
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  currentRoundNumber: round,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    recordable: false,
    bet: Money.fromNum(10, isoCode: 'USDT'),
  ),
);

const _rounds = [
  GameRound(number: 1, status: .resigned, winnerSide: .white),
  GameRound(number: 2, status: .resigned, winnerSide: .black),
  GameRound(number: 3, status: .resigned, winnerSide: .white),
];

/// The app's own `/:id` route, as go_router_builder generated it — so what is
/// under test is the generated query parsing, not a hand-built GameRoute.
GoRoute get _generatedGameRoute => ($rootShellRouteData as ShellRoute).routes
    .whereType<GoRoute>()
    .singleWhere((route) => route.path == '/:id');

/// Opens [location] and returns the rounds the analysis was asked for.
///
/// [isPreloaded] opens it from another page that already holds the game —
/// so the page finds the state there on its first build, instead of waiting
/// for it. [frames], when given, is the feed, for a test that plays the game
/// on; otherwise the feed is one frame of a match in [status].
Future<Set<int>> _open(
  WidgetTester tester,
  String location, {
  GameStatus status = .resigned,
  bool isPreloaded = false,
  StreamController<GameState>? frames,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final asked = <int>{};
  final route = _generatedGameRoute;

  final router = GoRouter(
    initialLocation: isPreloaded ? '/' : location,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
      GoRoute(
        path: route.path,
        builder: (context, state) =>
            Scaffold(body: route.builder!(context, state)),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...quietCoachOverrides(_gameId),
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(_gameId).overrideWith(
          () => _StubGameStateFeed(
            frames?.stream ?? Stream.value(_match(status)),
          ),
        ),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(
          _gameId,
        ).overrideWith(() => _StubSpectatorsFeed()),
        gameRoundsProvider(_gameId).overrideWith((ref) async => _rounds),
        for (final round in [1, 2, 3, 4])
          gameAnalysisFeedProvider(
            _gameId,
            round,
          ).overrideWith(() => _RecordingAnalysisFeed(asked)),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
          builder: (context, child) => Consumer(
            builder: (context, ref, _) {
              if (isPreloaded) ref.watch(gameStateFeedProvider(_gameId));

              return child!;
            },
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));

  if (isPreloaded) {
    router.go(location);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  return asked;
}

int _analysedRound(WidgetTester tester) =>
    tester.widget<AnalysisView>(find.byType(AnalysisView)).round;

/// Delivers [frame] and lets the page settle on it.
Future<void> _send(
  WidgetTester tester,
  StreamController<GameState> frames,
  GameState frame,
) async {
  frames.add(frame);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// The frames of a test that plays the game on, starting from [first].
StreamController<GameState> _framesFrom(GameState first) {
  final frames = StreamController<GameState>()..add(first);

  addTearDown(frames.close);

  return frames;
}

void main() {
  group('the location of a game', () {
    test('a single game is its id, as it always was', () {
      expect(const GameRoute('g1').location, '/g1');
    });

    test('a round of a series names the round', () {
      expect(const GameRoute('g1', round: 2).location, '/g1?round=2');
    });
  });

  group('a link to one round of a finished match', () {
    testWidgets('opens the analysis on that round', (tester) async {
      await _open(tester, '/g1?round=1');

      expect(_analysedRound(tester), 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('never shows the last round on the way there', (tester) async {
      final asked = await _open(tester, '/g1?round=1');

      expect(asked, {1});
    });

    testWidgets('leaves the plain link on the last round', (tester) async {
      await _open(tester, '/g1');

      expect(_analysedRound(tester), 3);
    });

    testWidgets('opens on that round over a game already loaded', (
      tester,
    ) async {
      // The state is there on the page's first build, where no provider may
      // change; the round is set once that frame is done.
      await _open(tester, '/g1?round=2', isPreloaded: true);

      expect(_analysedRound(tester), 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ignores a round the match never had', (tester) async {
      await _open(tester, '/g1?round=7');

      expect(_analysedRound(tester), 3);
    });

    testWidgets('ignores a round that is not a number', (tester) async {
      await _open(tester, '/g1?round=first');

      expect(find.byType(GamePage), findsOneWidget);
      expect(_analysedRound(tester), 3);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a round on a live game is harmless', (tester) async {
    // A live board has no analysis to point; the link must not leave a round
    // behind for the analysis to open on once the game does end.
    await _open(tester, '/g1?round=1', status: .inProgress);

    expect(find.byType(GamePage), findsOneWidget);
    expect(find.byType(AnalysisView), findsNothing);
    expect(tester.takeException(), isNull);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(GamePage)),
    );

    expect(container.read(analysisCursorProvider(_gameId)).round, isNull);
  });

  group('a link is weighed once, against the first state', () {
    testWidgets('so it does not lie in wait for a live game to end', (
      tester,
    ) async {
      final frames = _framesFrom(_match(.inProgress));

      await _open(tester, '/g1?round=1', frames: frames);

      // Held open from outside, as anything else on the page might hold it:
      // what keeps the link from landing late must be the page's own word,
      // not the cursor happening to be thrown away in between.
      final hold = ProviderScope.containerOf(
        tester.element(find.byType(GamePage)),
      ).listen(analysisCursorProvider(_gameId), (_, _) {});

      addTearDown(hold.close);

      await _send(tester, frames, _match(.resigned));

      expect(_analysedRound(tester), 3);
    });

    testWidgets('so a later frame does not pull the analysis back to it', (
      tester,
    ) async {
      final frames = _framesFrom(_match(.resigned));

      await _open(tester, '/g1?round=1', frames: frames);

      expect(_analysedRound(tester), 1);

      ProviderScope.containerOf(
        tester.element(find.byType(GamePage)),
      ).read(analysisCursorProvider(_gameId).notifier).selectRound(3);

      await _send(tester, frames, _match(.resigned));

      expect(_analysedRound(tester), 3);
    });

    testWidgets('so a rematch played since ends on its own round', (
      tester,
    ) async {
      // The link opened round 1 of a finished match; the players then went
      // again. The round that just ended is the one to analyse, as it is for
      // any page that came by without a link.
      final frames = _framesFrom(_match(.resigned));

      await _open(tester, '/g1?round=1', frames: frames);

      expect(_analysedRound(tester), 1);

      await _send(tester, frames, _match(.inProgress, round: 4));
      await _send(tester, frames, _match(.resigned, round: 4));

      expect(_analysedRound(tester), 4);
    });
  });
}
