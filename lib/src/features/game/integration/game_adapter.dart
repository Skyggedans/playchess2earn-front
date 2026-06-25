import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

/// Public adapter: convert a REST `GameModel` into the `Game` domain entity.
Game decodeRestGame(GameModel model) => gameModelToGame(model);

/// Public adapter: convert a STOMP `StompGameModel` into the `Game` domain entity.
Game decodeRealtimeGame(StompGameModel model) => stompGameModelToGame(model);

/// Public converter: the shared wire [GameModelVariant] into the domain
/// [GameVariant]. Lets other features decode game variants without reaching
/// into the game data layer.
GameVariant decodeGameVariant(GameModelVariant model) =>
    gameModelModeToGameVariant(model);

/// Public converter: the concrete wire [GameModelSide] into the domain
/// [GameSide].
GameSide decodeGameSide(GameModelSide model) => switch (model) {
  .WHITE => .white,
  .BLACK => .black,
};
