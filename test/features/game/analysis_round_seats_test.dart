import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart'
    show GameAnalysisFeed;
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/analysis_block.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/board_block.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/analysis_board_position.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';

import '../../support/quiet_coach.dart';

const _gameId = 'g1';

/// The game feed without a socket behind it.
class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

/// No engine analysis yet: the panels wait, and nothing polls.
class _NoAnalysisYet extends GameAnalysisFeed {
  @override
  Stream<GameAnalysis> build(String gameId, int round) => const Stream.empty();
}

/// The series is over on round 2, which alice played as black: the rematch
/// swapped the colours (EG-501). She played round 1 as white.
final _series = GameState(
  receivedAt: DateTime(2026, 10, 2),
  id: _gameId,
  status: .resigned,
  currentRoundNumber: 2,
  whitePlayerNickname: 'bob',
  blackPlayerNickname: 'alice',
  ownSide: .black,
  isSpectator: false,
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

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(_series)),
        gameRoundsProvider(_gameId).overrideWith((ref) async => _rounds),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<GameSide?> sideOnTheBoard() async {
    container.listen(analysisOwnSideProvider(_gameId), (_, _) {});
    await container.read(gameStateFeedProvider(_gameId).future);
    await container.read(gameRoundsProvider(_gameId).future);

    return container.read(analysisOwnSideProvider(_gameId));
  }

  test('the last round faces the side the player had in it', () async {
    expect(await sideOnTheBoard(), GameSide.black);
  });

  test('an earlier round faces the side the player had in that one', () async {
    container.read(analysisCursorProvider(_gameId).notifier).selectRound(1);

    expect(await sideOnTheBoard(), GameSide.white);
  });

  testWidgets('the board after the game turns with the round on it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 500);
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
          analysisBoardPositionProvider(
            _gameId,
          ).overrideWithValue((fen: analysisStartFen, move: null)),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            home: const Scaffold(
              body: SizedBox(width: 400, child: BoardBlock(gameId: _gameId)),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    dc.Side orientation() => tester
        .widget<cg.StaticChessboard>(find.byType(cg.StaticChessboard))
        .orientation;

    expect(orientation(), dc.Side.black);

    ProviderScope.containerOf(
      tester.element(find.byType(BoardBlock)),
    ).read(analysisCursorProvider(_gameId).notifier).selectRound(1);
    await tester.pump();

    expect(orientation(), dc.Side.white);
  });

  testWidgets('the analysis of an earlier round names who sat where in it', (
    tester,
  ) async {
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
              body: SingleChildScrollView(
                child: AnalysisBlock(gameId: _gameId),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    bool isLeftOf(String nickname, String other) =>
        tester.getCenter(find.text(nickname)).dx <
        tester.getCenter(find.text(other)).dx;

    // Round 2, the last: bob white, on the left.
    expect(isLeftOf('bob', 'alice'), isTrue);

    ProviderScope.containerOf(
      tester.element(find.byType(AnalysisBlock)),
    ).read(analysisCursorProvider(_gameId).notifier).selectRound(1);
    await tester.pump();

    // Round 1: alice sat white.
    expect(isLeftOf('alice', 'bob'), isTrue);
  });
}
