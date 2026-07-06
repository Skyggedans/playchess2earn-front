import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

// Domain ↔ wire converters for the shared game taxonomy. The extensions are for
// call sites; the top-level `decode*` / `*ToGameModel*` functions exist for
// AutoMappr `TypeConverter` lists, which are `const` and so can't tear off an
// extension method.

extension GameVariantWire on GameVariant {
  GameModelVariant toModel() => switch (this) {
    .antiChess => .ANTICHESS,
    .atomic => .ATOMIC,
    .chess960 => .CHESS_960,
    .classic => .CLASSIC,
    .crazyHouse => .CRAZY_HOUSE,
    .horde => .HORDE,
    .kingOfTheHill => .KING_OF_HILL,
    .racingKings => .RACING_KINGS,
    .threeCheck => .THREE_CHECK,
  };
}

extension GameSpeedClassWire on GameSpeedClass {
  GameModelSpeed toModel() => switch (this) {
    .bullet => .BULLET,
    .blitz => .BLITZ,
    .rapid => .RAPID,
    .classical => .CLASSICAL,
  };
}

extension GameModelVariantDomain on GameModelVariant {
  GameVariant toDomain() => switch (this) {
    .ANTICHESS => .antiChess,
    .ATOMIC => .atomic,
    .CLASSIC => .classic,
    .CRAZY_HOUSE => .crazyHouse,
    .CHESS_960 => .chess960,
    .HORDE => .horde,
    .KING_OF_HILL => .kingOfTheHill,
    .RACING_KINGS => .racingKings,
    .THREE_CHECK => .threeCheck,
  };
}

extension GameModelSpeedDomain on GameModelSpeed {
  /// Correspondence has no chart bucket of its own, so it folds into classical.
  GameSpeedClass toDomain() => switch (this) {
    .BULLET => .bullet,
    .BLITZ => .blitz,
    .RAPID => .rapid,
    .CLASSICAL => .classical,
    .CORRESPONDENCE => .classical,
  };
}

extension GameModelSideDomain on GameModelSide {
  GameSide toDomain() => switch (this) {
    .WHITE => .white,
    .BLACK => .black,
  };
}

GameModelVariant gameVariantToGameModelMode(GameVariant source) =>
    source.toModel();

GameVariant gameModelModeToGameVariant(GameModelVariant source) =>
    source.toDomain();

GameVariant decodeGameVariant(GameModelVariant model) => model.toDomain();

GameSide decodeGameSide(GameModelSide model) => model.toDomain();

GameSpeedClass decodeGameSpeed(GameModelSpeed model) => model.toDomain();
