import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

const _standardStart =
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

/// The position each variant's diagram on the variants guide shows.
///
/// Six of the nine start from the standard array and differ only in their
/// rules, so their diagram is the standard one. Chess960 has 960 starts; the
/// guide draws position 0 (`BBQNNRKR`), labelled as one of them, because a
/// shuffled rank says more than a sentence about it. Horde and Racing Kings
/// have their own fixed arrays.
String variantStartFen(GameVariant variant) => switch (variant) {
  .classic ||
  .crazyHouse ||
  .kingOfTheHill ||
  .threeCheck ||
  .atomic ||
  .antiChess => _standardStart,
  .chess960 => 'bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w HFhf - 0 1',
  .horde =>
    'rnbqkbnr/pppppppp/8/1PP2PP1/PPPPPPPP/PPPPPPPP/PPPPPPPP/PPPPPPPP w kq - 0 1',
  .racingKings => '8/8/8/8/8/8/krbnNBRK/qrbnNBRQ w - - 0 1',
};
