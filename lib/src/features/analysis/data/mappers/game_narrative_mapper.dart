import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_narrative_model.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';

import 'game_narrative_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<GameNarrativeModel, GameNarrative>(),
], converters: _gameNarrativeConverters)
class GameNarrativeMapper extends $GameNarrativeMapper {}

const _gameNarrativeConverters = [
  TypeConverter<GameNarrativeModelStatus, GameNarrativeStatus>(
    gameNarrativeModelStatusToGameNarrativeStatus,
  ),
  TypeConverter<GameNarrativeModelLockReason, GameNarrativeLockReason>(
    gameNarrativeModelLockReasonToGameNarrativeLockReason,
  ),
];

GameNarrativeStatus gameNarrativeModelStatusToGameNarrativeStatus(
  GameNarrativeModelStatus source,
) => switch (source) {
  .PENDING => .pending,
  .READY => .ready,
  .FAILED => .failed,
  .LOCKED => .locked,
};

GameNarrativeLockReason gameNarrativeModelLockReasonToGameNarrativeLockReason(
  GameNarrativeModelLockReason source,
) => switch (source) {
  .SIGN_IN => .signIn,
  .UNLOCK => .unlock,
  .GAME_NOT_FINISHED => .gameNotFinished,
};

GameNarrative gameNarrativeModelToGameNarrative(GameNarrativeModel source) =>
    GameNarrativeMapper().convert<GameNarrativeModel, GameNarrative>(source);
