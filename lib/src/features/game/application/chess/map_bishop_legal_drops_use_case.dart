import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

class MapBishopLegalDropsUseCase {
  const MapBishopLegalDropsUseCase();

  /// The squares each piece in hand may be dropped on, by role — the other
  /// half of what [legalMovesOf] offers in crazyhouse. A pawn is never
  /// offered the first or last rank, and in check only the squares that
  /// block it are. Pass [legal] when the position's legal moves are already
  /// at hand; they are not cheap.
  IMap<PieceRole, ISet<String>> call(
    bishop.Game game, [
    List<bishop.Move>? legal,
  ]) => (legal ?? legalMovesOf(game)).whereType<bishop.DropMove>().fold(
    const IMapConst({}),
    (drops, drop) {
      final role = _roles[game.variant.pieces[drop.piece].symbol.toUpperCase()];
      final square = game.size.squareName(drop.to);

      if (role == null) return drops;

      return drops.update(
        role,
        (squares) => squares.add(square),
        ifAbsent: () => ISet({square}),
      );
    },
  );
}

const _roles = {
  'P': PieceRole.pawn,
  'N': PieceRole.knight,
  'B': PieceRole.bishop,
  'R': PieceRole.rook,
  'Q': PieceRole.queen,
};
