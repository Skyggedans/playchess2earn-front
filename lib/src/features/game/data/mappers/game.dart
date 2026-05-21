import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';

import 'game.auto_mappr.dart';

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
], converters: converters)
class GameMapper extends $GameMapper {
  static DateTime getReceivedAt(_) => DateTime.now();
}
