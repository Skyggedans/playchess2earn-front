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
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/analysis_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';

import '../../support/quiet_coach.dart';

const _gameId = 'g1';

final _game = AppLocale.en.buildSync().game;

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

GameState _state({required GameStatus status, int round = 2}) => GameState(
  receivedAt: DateTime(2026, 11, 18),
  id: _gameId,
  status: status,
  currentRoundNumber: round,
  whitePlayerNickname: 'winged004',
  blackPlayerNickname: 'qwerty56',
  ownSide: .black,
  isSpectator: false,
);

Future<void> _pump(
  WidgetTester tester,
  GameState gameState,
  List<GameRound> rounds,
) async {
  tester.view.physicalSize = const Size(500, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        ...quietCoachOverrides(_gameId),
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
        gameRoundsProvider(_gameId).overrideWith((ref) async => rounds),
        for (final round in [1, 2])
          gameAnalysisFeedProvider(
            _gameId,
            round,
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

/// The scoreboard over the analysis names the winner, as the mockup's does —
/// "qwerty56 wins", not "Black is victorious" — while a draw stays a draw
/// (EG-773).
void main() {
  testWidgets('a decided round names its winner', (tester) async {
    await _pump(tester, _state(status: .resigned), const [
      GameRound(
        number: 1,
        status: .resigned,
        winnerSide: .black,
        whitePlayerNickname: 'qwerty56',
        blackPlayerNickname: 'winged004',
      ),
      GameRound(
        number: 2,
        status: .resigned,
        winnerSide: .black,
        whitePlayerNickname: 'winged004',
        blackPlayerNickname: 'qwerty56',
      ),
    ]);

    expect(find.text(_game.playerWins(nickname: 'qwerty56')), findsOneWidget);
    expect(
      find.text(_game.sideIsVictorious(context: SideContext.black)),
      findsNothing,
    );

    // Round 1 was the other way round: black was winged004 then.
    ProviderScope.containerOf(
      tester.element(find.byType(AnalysisBlock)),
    ).read(analysisCursorProvider(_gameId).notifier).selectRound(1);
    await tester.pump();

    expect(find.text(_game.playerWins(nickname: 'winged004')), findsOneWidget);
  });

  testWidgets('a winner with no name on the seat is named by colour', (
    tester,
  ) async {
    await _pump(
      tester,
      _state(
        status: .resigned,
        round: 1,
      ).copyWith(whitePlayerNickname: null, winnerSide: GameSide.white),
      const [],
    );

    expect(
      find.text(_game.sideIsVictorious(context: SideContext.white)),
      findsOneWidget,
    );
  });

  testWidgets('a draw keeps its wording', (tester) async {
    await _pump(tester, _state(status: .drawn, round: 1), const [
      GameRound(
        number: 1,
        status: .drawn,
        whitePlayerNickname: 'winged004',
        blackPlayerNickname: 'qwerty56',
      ),
    ]);

    // The ending line under it may say "Draw" too.
    expect(find.text(_game.draw), findsWidgets);
    expect(find.textContaining('wins'), findsNothing);
  });
}
