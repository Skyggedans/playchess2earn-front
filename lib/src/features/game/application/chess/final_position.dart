import 'package:dartchess/dartchess.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// Whether [fen] is checkmate or stalemate for the side to move — what a
/// past round's ending text is derived from, the backend storing only a
/// coarse status. Neither when there is no position or it does not read.
///
/// A crazyhouse position is read by its own rules: a side with a piece in
/// hand is not stalemated while it can drop it, nor mated while a drop can
/// block the check. Every other variant is read as it always was.
({bool isCheckmate, bool isStalemate}) finalPositionOf(
  String? fen,
  GameVariant? variant,
) {
  if (fen == null) return (isCheckmate: false, isStalemate: false);

  try {
    final setup = Setup.parseFen(fen);
    final Position position = variant == .crazyHouse
        ? Crazyhouse.fromSetup(setup)
        : Chess.fromSetup(setup);

    return (
      isCheckmate: position.isCheckmate,
      isStalemate: position.isStalemate,
    );
  } on Object {
    return (isCheckmate: false, isStalemate: false);
  }
}
