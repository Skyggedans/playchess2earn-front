import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/history_block.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _gameId = 'g1';

/// The game feed without a socket behind it.
class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

final _whiteToMove = GameState(
  receivedAt: DateTime(2026),
  id: _gameId,
  status: .inProgress,
  ownSide: .white,
  currentSide: .white,
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
);

Future<cg.Chessboard> _pumpBoard(
  WidgetTester tester, {
  required bool isFlipped,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      // A null user keeps the board on default appearance with no authenticated
      // fetch behind it.
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 360,
              child: RawBoard(gameState: _whiteToMove, isFlipped: isFlipped),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();

  return tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));
}

void main() {
  testWidgets('a white player sees the board from the white side', (
    tester,
  ) async {
    final board = await _pumpBoard(tester, isFlipped: false);

    expect(board.orientation, dc.Side.white);
  });

  testWidgets('flipping it turns the board round', (tester) async {
    final board = await _pumpBoard(tester, isFlipped: true);

    expect(board.orientation, dc.Side.black);
  });

  test('the flip is off until asked for, and toggles', () {
    final container = ProviderContainer();

    addTearDown(container.dispose);

    expect(container.read(boardFlippedProvider(_gameId)), isFalse);

    container.read(boardFlippedProvider(_gameId).notifier).toggle();

    expect(container.read(boardFlippedProvider(_gameId)), isTrue);

    container.read(boardFlippedProvider(_gameId).notifier).toggle();

    expect(container.read(boardFlippedProvider(_gameId)), isFalse);
  });

  Future<ProviderContainer> pumpMoveCard(
    WidgetTester tester, {
    required bool isWatchedElsewhere,
  }) async {
    final container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(_whiteToMove)),
      ],
    );

    addTearDown(container.dispose);

    // Stands in for the board, which watches the flip in the real page and is
    // what keeps the autoDispose provider alive between builds.
    if (isWatchedElsewhere) {
      final sub = container.listen(boardFlippedProvider(_gameId), (_, _) {});

      addTearDown(sub.close);
    }

    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: const Scaffold(body: HistoryBlock(gameId: _gameId)),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    return container;
  }

  testWidgets('the flip button does not reach for a disposed provider', (
    tester,
  ) async {
    // Nothing else watching: the move card builds first in the real page too,
    // and a notifier captured at build time is dead by the time it is tapped.
    await pumpMoveCard(tester, isWatchedElsewhere: false);

    await tester.tap(find.byIcon(Icons.cached));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping it turns the board the player is looking at', (
    tester,
  ) async {
    final container = await pumpMoveCard(tester, isWatchedElsewhere: true);

    expect(container.read(boardFlippedProvider(_gameId)), isFalse);

    await tester.tap(find.byIcon(Icons.cached));
    await tester.pump();

    expect(container.read(boardFlippedProvider(_gameId)), isTrue);
  });

  test('two boards flip independently', () {
    final container = ProviderContainer();

    addTearDown(container.dispose);

    container.read(boardFlippedProvider(_gameId).notifier).toggle();

    expect(container.read(boardFlippedProvider('g2')), isFalse);
  });
}
