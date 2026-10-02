// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:chessground/chessground.dart' as cg;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/pocket_block.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/analysis_board_position.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _gameId = 'g1';

class _Flipped extends BoardFlipped {
  @override
  bool build(String gameId) => true;
}

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

/// A live crazyhouse board after 1.e4 d5 2.exd5 Qxd5: a pawn in each hand,
/// white — the viewer, unless a spectator — to move.
GameState _live({
  GameVariant variant = .crazyHouse,
  GameSide? ownSide = .white,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 30),
  status: .inProgress,
  currentSide: .white,
  ownSide: ownSide,
  isSpectator: ownSide == null,
  lobbyGame: Game.defaults().copyWith(id: _gameId, variant: variant),
  fen: 'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR[Pp] w KQkq - 0 3',
  pockets: {Piece.whitePawn: 1, Piece.blackPawn: 1}.lock,
  legalDrops: {
    PieceRole.pawn: {'e3', 'e4'}.lock,
  }.lock,
);

Future<void> _pump(
  WidgetTester tester,
  GameState gameState, {
  bool isFlipped = false,
  String? analysedFen,
  List<GameRound> rounds = const [],
}) async {
  tester.view.physicalSize = const Size(500, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
        // After the game the hands turn by the seats of the round on the
        // analysis board, which the round list names.
        gameRoundsProvider(_gameId).overrideWith((ref) async => rounds),
        if (isFlipped) boardFlippedProvider(_gameId).overrideWith(_Flipped.new),
        if (analysedFen != null)
          analysisBoardPositionProvider(
            _gameId,
          ).overrideWithValue((fen: analysedFen, move: null)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: Column(
                children: [
                  const BoardPocket(gameId: _gameId, edge: .top),
                  SizedBox.square(
                    dimension: 400,
                    child: RawBoard(gameState: gameState, isFlipped: isFlipped),
                  ),
                  const BoardPocket(gameId: _gameId, edge: .bottom),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Finder _slot(String side) => find.byKey(E2eKeys.pocketSlot(side, 'pawn'));

bool _isDraggable(String side) => find
    .descendant(
      of: _slot(side),
      matching: find.byWidgetPredicate((widget) => widget is Draggable),
    )
    .evaluate()
    .isNotEmpty;

void main() {
  testWidgets(
    'GR-DROP-01: a board that is not crazyhouse has no hand to drop from',
    (tester) async {
      await _pump(tester, _live(variant: .classic));

      expect(_slot('white'), findsNothing);
      expect(_slot('black'), findsNothing);
      expect(
        tester
            .widget<cg.Chessboard>(find.byType(cg.Chessboard))
            .settings
            .enableDrops,
        isFalse,
      );
    },
  );

  testWidgets("the player's hand is below the board, the opponent's above", (
    tester,
  ) async {
    await _pump(tester, _live());

    expect(
      tester.getCenter(_slot('white')).dy,
      greaterThan(tester.getCenter(find.byType(cg.Chessboard)).dy),
    );
    expect(
      tester.getCenter(_slot('black')).dy,
      lessThan(tester.getCenter(find.byType(cg.Chessboard)).dy),
    );
  });

  testWidgets('a flipped board takes the hands with it', (tester) async {
    await _pump(tester, _live(), isFlipped: true);

    expect(
      tester.getCenter(_slot('white')).dy,
      lessThan(tester.getCenter(find.byType(cg.Chessboard)).dy),
    );
  });

  testWidgets('only the player can drag from a hand, and only their own', (
    tester,
  ) async {
    await _pump(tester, _live());

    expect(_isDraggable('white'), isTrue);
    expect(_isDraggable('black'), isFalse);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, _live(ownSide: null));

    expect(_slot('white'), findsOneWidget);
    expect(_slot('black'), findsOneWidget);
    expect(_isDraggable('white'), isFalse);
    expect(_isDraggable('black'), isFalse);
  });

  testWidgets('after the game the hands follow the analysis board', (
    tester,
  ) async {
    await _pump(
      tester,
      _live().copyWith(status: .resigned),
      analysedFen:
          'rnk2bnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Bpp w KQ - 0 5',
    );

    final count = find.descendant(
      of: find.byKey(E2eKeys.pocketCount('black', 'pawn')),
      matching: find.byType(Text),
    );

    expect(tester.widget<Text>(count).data, '2');
    expect(_isDraggable('white'), isFalse);
  });

  testWidgets(
    "after the game the player's hand is below the board in every round",
    (tester) async {
      // Alice played the last round, round 2, as white, and round 1 as black:
      // every rematch swaps the colours (EG-501).
      await _pump(
        tester,
        _live().copyWith(
          status: .resigned,
          currentRoundNumber: 2,
          whitePlayerNickname: 'alice',
          blackPlayerNickname: 'bob',
        ),
        rounds: const [
          GameRound(
            number: 1,
            status: .resigned,
            whitePlayerNickname: 'bob',
            blackPlayerNickname: 'alice',
          ),
          GameRound(
            number: 2,
            status: .resigned,
            whitePlayerNickname: 'alice',
            blackPlayerNickname: 'bob',
          ),
        ],
        analysedFen:
            'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Pp w KQkq - 0 3',
      );

      final boardY = tester.getCenter(find.byType(cg.Chessboard)).dy;

      expect(tester.getCenter(_slot('white')).dy, greaterThan(boardY));

      ProviderScope.containerOf(
        tester.element(find.byType(RawBoard)),
      ).read(analysisCursorProvider(_gameId).notifier).selectRound(1);
      await tester.pump();

      expect(tester.getCenter(_slot('black')).dy, greaterThan(boardY));
    },
  );
}
