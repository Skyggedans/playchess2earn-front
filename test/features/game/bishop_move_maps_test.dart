import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_history_to_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';

const _apply = ApplyMoveOrUndoToBishopUseCase();

/// Crazyhouse after 1.e4 d5 2.exd5 Qxd5: a pawn in each hand.
bishop.Game _afterQxd5() {
  final game = bishop.Game(variant: mapGameVariantToBishopVariant(.crazyHouse));

  for (final (index, san) in ['e4', 'd5', 'exd5', 'Qxd5'].indexed) {
    _apply.loadMove(game, Move(number: index + 1, san: san));
  }

  return game;
}

void main() {
  // The legal-move map is keyed by the square a piece moves from, which a
  // drop has none of; bishop writes a drop as `p@e3`, and cutting it like a
  // square gave the board a `p@` origin.
  test('the legal-move map holds squares only', () {
    final legalMoves = const MapBishopLegalMovesUseCase()(_afterQxd5());

    expect(legalMoves.keys, everyElement(matches(RegExp(r'^[a-h][1-8]$'))));
    expect(legalMoves['d2'], contains('d3'));
    expect(legalMoves.values, everyElement(isNotEmpty));
  });

  // Lichess lets a pawn dropped on its second rank open with two squares;
  // bishop's standard rule ties the double step to a piece that has never
  // moved, which a dropped one is not.
  test('a pawn dropped on its second rank may move two squares', () {
    final game = _afterQxd5();

    _apply.loadMove(game, const Move(number: 5, to: 'e2', san: 'P@e2'));
    _apply.loadMove(game, const Move(number: 6, san: 'Nf6'));

    expect(game.history.length, 7);
    expect(game.getMoveSan('e4'), isNotNull);
  });

  test('a dropped piece comes from nowhere in the history', () {
    final game = _afterQxd5();

    _apply.loadMove(game, const Move(number: 5, to: 'e3', san: 'P@e3'));

    final history = const MapBishopHistoryToMovesUseCase()(game);

    expect(history.last.from, isNull);
    expect(history.last.to, 'e3');
    expect(history.last.san, endsWith('@e3'));
    expect(history.last.number, 5);
  });
}
