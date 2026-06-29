import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_analysis_model.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';

import 'game_analysis_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<GameAnalysisModel, GameAnalysis>(),
  MapType<MoveAnalysisModel, MoveAnalysis>(
    fields: [Field('quality', custom: GameAnalysisMapper.quality)],
  ),
  MapType<PlayerAccuracyModel, PlayerAccuracy>(),
], converters: _gameAnalysisConverters)
class GameAnalysisMapper extends $GameAnalysisMapper {
  /// `judgment` is renamed to `quality`; an absent flag (null) means the move
  /// was sound.
  static MoveQuality? quality(MoveAnalysisModel model) =>
      switch (model.judgment) {
        .inaccuracy => .inaccuracy,
        .mistake => .mistake,
        .blunder => .blunder,
        null => null,
      };
}

const _gameAnalysisConverters = [
  TypeConverter<GameAnalysisModelStatus, GameAnalysisStatus>(
    gameAnalysisModelStatusToGameAnalysisStatus,
  ),
  TypeConverter<MoveAnalysisModelSide, MoveSide>(
    moveAnalysisModelSideToMoveSide,
  ),
];

GameAnalysisStatus gameAnalysisModelStatusToGameAnalysisStatus(
  GameAnalysisModelStatus source,
) => switch (source) {
  .PENDING => .pending,
  .READY => .ready,
  .FAILED => .failed,
};

MoveSide moveAnalysisModelSideToMoveSide(MoveAnalysisModelSide source) =>
    switch (source) {
      .white => .white,
      .black => .black,
    };

GameAnalysis gameAnalysisModelToGameAnalysis(GameAnalysisModel source) =>
    GameAnalysisMapper().convert<GameAnalysisModel, GameAnalysis>(source);
