import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/data/models/game_round_model.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';

import 'game_round_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<GameRoundModel, GameRound>(
    fields: [
      Field('status', custom: GameRoundMapper.status),
      Field('isAnnulled', from: 'annulled'),
    ],
  ),
], converters: _gameRoundConverters)
class GameRoundMapper extends $GameRoundMapper {
  /// Round history only surfaces terminal statuses; anything else stays null.
  static GameStatus? status(GameRoundModel model) => switch (model.status) {
    .CANCEL => .aborted,
    .DRAW => .drawn,
    .FINISH => .finished,
    .FORFEIT => .forfeited,
    .RESIGN => .resigned,
    .TIMEOUT => .timedOut,
    _ => null,
  };
}

const _gameRoundConverters = [
  TypeConverter<GameModelSide, GameSide>(decodeGameSide),
  TypeConverter<GameStateModelConclusionReason, GameConclusionReason>(
    gameStateModelConclusionReasonToEntity,
  ),
];

GameRound gameRoundModelToGameRound(GameRoundModel source) =>
    GameRoundMapper().convert<GameRoundModel, GameRound>(source);
