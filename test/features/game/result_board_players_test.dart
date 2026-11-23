import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart'
    show GameAnalysisFeed;
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/analysis/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/analysis_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/quiet_coach.dart';

const _gameId = 'g1';

const _bob = User(
  id: 1,
  nickname: 'bob',
  rating: 1163,
  avatarUrl: 'https://cdn.example/bob.png',
);

const _alice = User(id: 2, nickname: 'alice', rating: 1269);

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _NoAnalysisYet extends GameAnalysisFeed {
  @override
  Stream<GameAnalysis> build(String gameId, int round) => const Stream.empty();
}

/// Round 2 is the last: bob white and the winner, alice black. Round 1 had
/// the colours the other way round (EG-501).
final _series = GameState(
  receivedAt: DateTime(2026, 11, 16),
  id: _gameId,
  status: .resigned,
  winnerSide: .white,
  currentRoundNumber: 2,
  whitePlayerNickname: 'bob',
  blackPlayerNickname: 'alice',
  whiteRatingDelta: 8,
  blackRatingDelta: -8,
  ownSide: .black,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(whitePlayer: _bob, blackPlayer: _alice),
);

const _rounds = [
  GameRound(
    number: 1,
    status: .resigned,
    winnerSide: .white,
    whitePlayerNickname: 'alice',
    blackPlayerNickname: 'bob',
  ),
  GameRound(
    number: 2,
    status: .resigned,
    winnerSide: .white,
    whitePlayerNickname: 'bob',
    blackPlayerNickname: 'alice',
  ),
];

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...quietCoachOverrides(_gameId),
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(_series)),
        gameRoundsProvider(_gameId).overrideWith((ref) async => _rounds),
        for (final round in _rounds)
          gameAnalysisFeedProvider(
            _gameId,
            round.number,
          ).overrideWith(_NoAnalysisYet.new),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: SingleChildScrollView(child: AnalysisBlock(gameId: _gameId)),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

AnalysisResultInfo _result(WidgetTester tester) =>
    tester.widget<AnalysisView>(find.byType(AnalysisView)).result;

void main() {
  // The mockup's result board seats each player with their avatar, their
  // rating and what the game did to it — ▲ for a gain, ▼ for a loss (EG-749).
  testWidgets('each player on the result board carries avatar, rating and '
      'delta', (tester) async {
    await _pump(tester);

    final result = _result(tester);

    expect(result.white?.avatarUrl, _bob.avatarUrl);
    expect(result.white?.rating, 1163);
    expect(result.white?.ratingDelta, 8);
    expect(result.black?.rating, 1269);
    expect(result.black?.ratingDelta, -8);

    expect(find.byType(UserAvatar), findsNWidgets(2));
    expect(find.text('1163'), findsOneWidget);
    expect(find.text('1269'), findsOneWidget);
    expect(find.text('▲8'), findsOneWidget);
    expect(find.text('▼8'), findsOneWidget);
  });

  testWidgets('an earlier round with the colours swapped keeps each delta '
      'with its player', (tester) async {
    await _pump(tester);

    ProviderScope.containerOf(
      tester.element(find.byType(AnalysisBlock)),
    ).read(analysisCursorProvider(_gameId).notifier).selectRound(1);
    await tester.pump();

    final result = _result(tester);

    expect(result.whiteNickname, 'alice');
    expect(result.white?.rating, 1269);
    expect(result.white?.ratingDelta, -8);
    expect(result.black?.rating, 1163);
    expect(result.black?.ratingDelta, 8);
  });

  testWidgets('a casual game shows no delta at all', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...quietCoachOverrides(_gameId),
          gameAnalysisFeedProvider(_gameId, 1).overrideWith(_NoAnalysisYet.new),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: AnalysisView(
                  gameId: _gameId,
                  round: 1,
                  result: AnalysisResultInfo(
                    whiteNickname: 'bob',
                    blackNickname: 'alice',
                    whiteScore: '1',
                    blackScore: '0',
                    outcome: .whiteWon,
                    headline: 'White is victorious',
                    endingText: 'by resignation',
                    white: AnalysisPlayerInfo(rating: 1163),
                    black: AnalysisPlayerInfo(rating: 1269),
                  ),
                  navigation: AnalysisNavigation(
                    currentPly: null,
                    onSeek: _ignoreSeek,
                    onFirst: _ignore,
                    onPrevious: _ignore,
                    onNext: _ignore,
                    onLast: _ignore,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('▲'), findsNothing);
    expect(find.textContaining('▼'), findsNothing);
    expect(find.text('1163'), findsOneWidget);
  });
}

void _ignore() {}

void _ignoreSeek(int _) {}
