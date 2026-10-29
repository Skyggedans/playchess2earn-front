import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/data/models/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';

import 'game_presence_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<GamePresenceModel, GamePresence>(
    fields: [
      Field('forfeitDeadline', custom: GamePresenceMapper.getForfeitDeadline),
      Field(
        'whiteCaptureDeadline',
        custom: GamePresenceMapper.getWhiteCaptureDeadline,
      ),
      Field(
        'blackCaptureDeadline',
        custom: GamePresenceMapper.getBlackCaptureDeadline,
      ),
    ],
  ),
])
class GamePresenceMapper extends $GamePresenceMapper {
  /// The frame carries the deadline as epoch ms.
  static DateTime? getForfeitDeadline(GamePresenceModel? source) =>
      _fromEpochMs(source?.forfeitDeadline);

  /// The frame carries white's capture deadline (`wcd`) as epoch ms.
  static DateTime? getWhiteCaptureDeadline(GamePresenceModel? source) =>
      _fromEpochMs(source?.whiteCaptureDeadline);

  /// The frame carries black's capture deadline (`bcd`) as epoch ms.
  static DateTime? getBlackCaptureDeadline(GamePresenceModel? source) =>
      _fromEpochMs(source?.blackCaptureDeadline);

  static DateTime? _fromEpochMs(int? epochMs) =>
      epochMs == null ? null : DateTime.fromMillisecondsSinceEpoch(epochMs);
}

GamePresence gamePresenceModelToEntity(GamePresenceModel source) =>
    GamePresenceMapper().convert<GamePresenceModel, GamePresence>(source);
