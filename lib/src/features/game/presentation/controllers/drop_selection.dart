import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'drop_selection.g.dart';

/// The piece of the player's hand a tap has chosen, waiting for the square
/// the next tap on the board names; null while none is. One per board, so
/// the hand beside it and the board under it agree on it.
@riverpod
class DropSelection extends _$DropSelection {
  @override
  PieceRole? build(String gameId) => null;

  void choose(PieceRole? role) => state = role;
}
