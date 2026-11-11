import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/enrich_game_state_from_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_history_to_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_drops_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/piece_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/move_cell.dart';

const _apply = ApplyMoveOrUndoToBishopUseCase();

const _enrich = EnrichGameStateFromBishopUseCase(
  mapHistoryToMoves: MapBishopHistoryToMovesUseCase(),
  mapLegalMoves: MapBishopLegalMovesUseCase(),
  mapLegalDrops: MapBishopLegalDropsUseCase(),
);

/// 1. e4 e5 2. Nf3 on a classic board.
bishop.Game _afterNf3() {
  final game = bishop.Game(variant: mapGameVariantToBishopVariant(.classic));

  for (final (index, san) in ['e4', 'e5', 'Nf3'].indexed) {
    _apply.loadMove(game, Move(number: index + 1, san: san));
  }

  return game;
}

Future<void> _pumpCell(
  WidgetTester tester, {
  required String san,
  Duration? spent,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 140,
              child: MoveCell(
                gameId: 'g1',
                move: Move(number: 3, san: san),
                spent: spent,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// The move list says how long each move took and draws the piece that made
/// it (EG-732). The list is rebuilt from the board, which knows no times; the
/// server's frames do, and they are carried across.
void main() {
  group('the time of each ply', () {
    test('comes from a full frame, which names every ply', () {
      final state = _enrich(
        state: GameState(
          receivedAt: DateTime(2026, 11, 11),
          moves: const [
            Move(number: 1, san: 'e4', playedAtMs: 1000),
            Move(number: 2, san: 'e5', playedAtMs: 4000),
            Move(number: 3, san: 'Nf3', playedAtMs: 9000),
          ],
        ),
        bishopGame: _afterNf3(),
      );

      expect(state.history.map((move) => move.playedAtMs), [1000, 4000, 9000]);
    });

    test(
      'is kept from earlier frames when a move frame names only its own',
      () {
        final state = _enrich(
          state: GameState(
            receivedAt: DateTime(2026, 11, 11),
            lastMove: const Move(san: 'Nf3', playedAtMs: 9000),
          ),
          bishopGame: _afterNf3(),
          knownTimes: const {1: 1000, 2: 4000},
        );

        expect(state.history.map((move) => move.playedAtMs), [
          1000,
          4000,
          9000,
        ]);
      },
    );

    test('is absent where no frame has said it', () {
      final state = _enrich(
        state: GameState(receivedAt: DateTime(2026, 11, 11)),
        bishopGame: _afterNf3(),
      );

      expect(state.history.map((move) => move.playedAtMs), [null, null, null]);
    });
  });

  group('a move in the list', () {
    testWidgets('draws the piece that moved in place of its letter, and says '
        'how long it took', (tester) async {
      await _pumpCell(tester, san: 'Nf3', spent: const Duration(seconds: 7));

      expect(find.byType(PieceIcon), findsOneWidget);
      expect(find.text('f3'), findsOneWidget);
      expect(find.text('Nf3'), findsNothing);
      expect(find.text('7s'), findsOneWidget);
    });

    testWidgets('writes a pawn move as it is, with no time when none is '
        'known', (tester) async {
      await _pumpCell(tester, san: 'e4');

      expect(find.byType(PieceIcon), findsNothing);
      expect(find.text('e4'), findsOneWidget);
    });
  });
}
