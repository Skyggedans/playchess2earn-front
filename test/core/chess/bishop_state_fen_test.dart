import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/chess/extensions.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';

void main() {
  // bishop writes a FEN for its current state only; this one is drawn from
  // any state of the history — which is what stepping back through the moves
  // shows. The hands in it were the game's current ones, so every past
  // crazyhouse position held today's pieces in hand.
  test(
    'a crazyhouse position from the history holds the hands it had then',
    () {
      final game = bishop.Game(
        variant: mapGameVariantToBishopVariant(.crazyHouse),
      );

      for (final (index, san) in ['e4', 'd5', 'exd5', 'Qxd5'].indexed) {
        const ApplyMoveOrUndoToBishopUseCase().loadMove(
          game,
          Move(number: index + 1, san: san),
        );
      }

      // history[0] is the start; history[3] follows 2.exd5, before 2…Qxd5.
      expect(game.history[0].fen(game), contains('[]'));
      expect(game.history[3].fen(game), contains('[P]'));
      expect(game.history[4].fen(game), contains('[Pp]'));
    },
  );
}
