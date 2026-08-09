import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/data/models/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';

import 'game_presence_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<GamePresenceModel, GamePresence>(
    fields: [
      Field('forfeitDeadline', custom: GamePresenceMapper.getForfeitDeadline),
    ],
  ),
])
class GamePresenceMapper extends $GamePresenceMapper {
  /// The frame carries the deadline as epoch ms.
  static DateTime? getForfeitDeadline(GamePresenceModel? source) {
    final deadline = source?.forfeitDeadline;

    return deadline == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(deadline);
  }
}

GamePresence gamePresenceModelToEntity(GamePresenceModel source) =>
    GamePresenceMapper().convert<GamePresenceModel, GamePresence>(source);
