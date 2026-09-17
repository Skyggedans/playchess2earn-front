import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

GameSide mapBishopColourToGameSide(bishop.Colour turn) => switch (turn) {
  0 => .white,
  1 => .black,
  _ => throw ArgumentError('Wrong turn value'),
};

bishop.Variant mapGameVariantToBishopVariant(GameVariant gameVariant) =>
    switch (gameVariant) {
      .classic => bishop.Variant.standard(),
      .chess960 => bishop.CommonVariants.chess960(),
      .antiChess => bishop.CommonVariants.antichess(),
      .atomic => bishop.CommonVariants.atomic(),
      // A pawn dropped on its second rank opens with two squares on lichess
      // and on the server; bishop's default ties the double step to a piece
      // that has never moved, and a dropped one has.
      .crazyHouse => bishop.CommonVariants.crazyhouse().copyWith(
        firstMoveOptions: bishop.FirstMoveOptions.ranks(
          [bishop.Bishop.rank2],
          [bishop.Bishop.rank7],
        ),
      ),
      .horde => bishop.CommonVariants.horde(),
      .kingOfTheHill => bishop.CommonVariants.kingOfTheHill(),
      .racingKings => bishop.CommonVariants.racingKings(),
      .threeCheck => bishop.CommonVariants.threeCheck(),
    };

IMap<Piece, int> getCapturedPiecesFromBishop(bishop.BishopState bishopState) =>
    bishopState
        .capturedPieces()
        .map((symbol, count) => MapEntry(Piece.fromSymbol(symbol), count))
        .lock;
