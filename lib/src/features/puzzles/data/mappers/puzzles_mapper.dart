import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';

import 'puzzles_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<PuzzleServeModel, PuzzleServe>(
    fields: [Field('servedAt', custom: PuzzlesMapper.servedAt)],
  ),
  MapType<PuzzleModeInfoModel, PuzzleModeInfo>(
    fields: [Field('isAvailable', from: 'available')],
  ),
  MapType<PuzzlePlayerModel, PuzzlePlayer>(),
  MapType<PuzzleSessionModel, PuzzleSession>(
    fields: [
      Field('serverNow', custom: PuzzlesMapper.serverNow),
      Field('deadlineAt', custom: PuzzlesMapper.deadlineAt),
    ],
  ),
  MapType<PuzzleMoveResultModel, PuzzleMoveResult>(
    fields: [
      Field('isCorrect', from: 'correct'),
      Field('isSolved', from: 'solved'),
    ],
  ),
  MapType<PuzzleHintResultModel, PuzzleHint>(),
  MapType<PuzzleStatsModel, PuzzleStats>(),
  MapType<PuzzleLeaderboardRowModel, PuzzleLeaderboardRow>(),
  MapType<PuzzleLeaderboardModel, PuzzleLeaderboard>(),
  MapType<PuzzleHubModel, PuzzleHub>(),
], converters: _puzzleConverters)
class PuzzlesMapper extends $PuzzlesMapper {
  static DateTime servedAt(PuzzleServeModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.servedAt);

  static DateTime serverNow(PuzzleSessionModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.serverNow);

  static DateTime? deadlineAt(PuzzleSessionModel model) {
    final deadline = model.deadlineAt;

    return deadline == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(deadline);
  }
}

const _puzzleConverters = [
  TypeConverter<PuzzleModeModel, PuzzleMode>(decodePuzzleMode),
  TypeConverter<PuzzleSessionStatusModel, PuzzleSessionStatus>(
    decodePuzzleSessionStatus,
  ),
  TypeConverter<PuzzlePlayerOutcomeModel, PuzzlePlayerOutcome>(
    decodePuzzlePlayerOutcome,
  ),
  TypeConverter<PuzzleAttemptResultModel, PuzzleAttemptResult>(
    decodePuzzleAttemptResult,
  ),
];

PuzzleMode decodePuzzleMode(PuzzleModeModel wire) => switch (wire) {
  .FREE => .free,
  .RUSH => .rush,
  .DUEL => .duel,
  .RACE => .race,
  .TOURNAMENT => .tournament,
  .UNKNOWN => .unknown,
};

PuzzleSessionStatus decodePuzzleSessionStatus(PuzzleSessionStatusModel wire) =>
    switch (wire) {
      .MATCHING => .matching,
      .COUNTDOWN => .countdown,
      .RUNNING => .running,
      .FINISHED => .finished,
      .SETTLED => .settled,
      .CANCELED => .canceled,
      .ABANDONED => .abandoned,
      .UNKNOWN => .unknown,
    };

PuzzlePlayerOutcome decodePuzzlePlayerOutcome(PuzzlePlayerOutcomeModel wire) =>
    switch (wire) {
      .PENDING => .pending,
      .WON => .won,
      .LOST => .lost,
      .CASHED_OUT => .cashedOut,
      .PLACED => .placed,
      .FORFEITED => .forfeited,
      .REFUNDED => .refunded,
      .UNKNOWN => .unknown,
    };

PuzzleAttemptResult decodePuzzleAttemptResult(PuzzleAttemptResultModel wire) =>
    switch (wire) {
      .PENDING => .pending,
      .SOLVED => .solved,
      .FAILED => .failed,
      .TIMED_OUT => .timedOut,
      .SKIPPED => .skipped,
      .UNKNOWN => .unknown,
    };

/// The one mapping that travels outward — the mode the player picked.
PuzzleModeModel encodePuzzleMode(PuzzleMode mode) => switch (mode) {
  .free => .FREE,
  .rush => .RUSH,
  .duel => .DUEL,
  .race => .RACE,
  .tournament => .TOURNAMENT,
  .unknown => .UNKNOWN,
};

PuzzleServe puzzleServeModelToEntity(PuzzleServeModel source) =>
    PuzzlesMapper().convert<PuzzleServeModel, PuzzleServe>(source);

List<PuzzleModeInfo> puzzleModesToEntities(List<PuzzleModeInfoModel> source) =>
    PuzzlesMapper()
        .convertIterable<PuzzleModeInfoModel, PuzzleModeInfo>(source)
        .toList();

PuzzleSession puzzleSessionModelToEntity(PuzzleSessionModel source) =>
    PuzzlesMapper().convert<PuzzleSessionModel, PuzzleSession>(source);

PuzzleMoveResult puzzleMoveResultModelToEntity(PuzzleMoveResultModel source) =>
    PuzzlesMapper().convert<PuzzleMoveResultModel, PuzzleMoveResult>(source);

PuzzleHint puzzleHintModelToEntity(PuzzleHintResultModel source) =>
    PuzzlesMapper().convert<PuzzleHintResultModel, PuzzleHint>(source);

PuzzleStats puzzleStatsModelToEntity(PuzzleStatsModel source) =>
    PuzzlesMapper().convert<PuzzleStatsModel, PuzzleStats>(source);

PuzzleLeaderboard puzzleLeaderboardModelToEntity(
  PuzzleLeaderboardModel source,
) => PuzzlesMapper().convert<PuzzleLeaderboardModel, PuzzleLeaderboard>(source);

PuzzleHub puzzleHubModelToEntity(PuzzleHubModel source) =>
    PuzzlesMapper().convert<PuzzleHubModel, PuzzleHub>(source);
