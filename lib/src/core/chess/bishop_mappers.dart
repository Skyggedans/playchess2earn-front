import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

GameSide mapBishopColourToGameSide(bishop.Colour turn) => switch (turn) {
  0 => GameSide.white,
  1 => GameSide.black,
  _ => throw ArgumentError('Wrong turn value'),
};

bishop.Variant mapGameVariantToBishopVariant(GameVariant gameVariant) =>
    switch (gameVariant) {
      GameVariant.classic => bishop.Variant.standard(),
      GameVariant.chess960 => bishop.CommonVariants.chess960(),
      GameVariant.antiChess => bishop.CommonVariants.antichess(),
      GameVariant.atomic => bishop.CommonVariants.atomic(),
      GameVariant.crazyHouse => bishop.CommonVariants.crazyhouse(),
      GameVariant.horde => bishop.CommonVariants.horde(),
      GameVariant.kingOfTheHill => bishop.CommonVariants.kingOfTheHill(),
      GameVariant.racingKings => bishop.CommonVariants.racingKings(),
      GameVariant.threeCheck => bishop.CommonVariants.threeCheck(),
    };

IMap<Piece, int> getCapturedPiecesFromBishop(bishop.BishopState bishopState) =>
    bishopState
        .capturedPieces()
        .map((symbol, count) => MapEntry(Piece.fromSymbol(symbol), count))
        .lock;
