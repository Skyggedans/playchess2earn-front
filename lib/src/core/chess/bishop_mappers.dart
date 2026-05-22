import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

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
      .crazyHouse => bishop.CommonVariants.crazyhouse(),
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
