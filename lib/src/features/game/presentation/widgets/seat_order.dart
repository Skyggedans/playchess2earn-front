import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// Which side sits where: [top] across the board from the viewer, [bottom]
/// nearest them. On the tablet's bar the top seat is the left plate and the
/// bottom one the right, as the mockup seats the opponent left of you.
typedef Seats = ({GameSide top, GameSide bottom});

/// The board's own orientation: the viewer's side at the bottom — white for a
/// spectator — until the board is flipped, which takes the seats with it.
Seats seatsFor({required GameSide? own, required bool isFlipped}) {
  final bottom = (own == .black) != isFlipped ? GameSide.black : GameSide.white;

  return (top: bottom.opposite, bottom: bottom);
}
