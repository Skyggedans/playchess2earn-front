import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/converters.dart';

import 'game_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<StompGameStateModel, GameState>(
    fields: [
      Field('lobbyGame', from: 'lobby'),
      // Field('offererNickname', from: 'offerNickname'),
      Field('receivedAt', custom: GameMapper.getReceivedAt),
    ],
  ),
  MapType<StompMoveModel, Move>(
    fields: [
      Field('from', from: 'fromSquare'),
      Field('to', from: 'toSquare'),
    ],
  ),
  MapType<Move, StompMoveModel>(
    fields: [
      Field('fromSquare', from: 'from'),
      Field('toSquare', from: 'to'),
    ],
  ),
], converters: featureConverters)
class GameMapper extends $GameMapper {
  static DateTime getReceivedAt(_) => DateTime.now();
}
