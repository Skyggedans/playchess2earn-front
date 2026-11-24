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
  MapType<PuzzlePlayerModel, PuzzlePlayer>(
    fields: [
      Field('isFinished', custom: PuzzlesMapper.isFinished),
      Field('payoutStatus', custom: PuzzlesMapper.payoutStatus),
    ],
  ),
  MapType<PuzzleSessionModel, PuzzleSession>(
    fields: [
      Field('serverNow', custom: PuzzlesMapper.serverNow),
      Field('deadlineAt', custom: PuzzlesMapper.deadlineAt),
      Field('startsAt', custom: PuzzlesMapper.startsAt),
    ],
  ),
  MapType<PuzzleOpenSeatPlayerModel, PuzzleOpenSeatPlayer>(),
  MapType<PuzzleOpenSeatModel, PuzzleOpenSeat>(
    fields: [Field('openedAt', custom: PuzzlesMapper.openedAt)],
  ),
  MapType<PuzzleDemoModel, PuzzleDemo>(),
  MapType<PuzzleMoveResultModel, PuzzleMoveResult>(
    fields: [
      Field('isCorrect', from: 'correct'),
      Field('isSolved', from: 'solved'),
    ],
  ),
  MapType<PuzzleHintResultModel, PuzzleHint>(),
  MapType<PuzzleMoveTelemetry, PuzzleMoveTelemetryModel>(),
  MapType<PuzzleStatsModel, PuzzleStats>(),
  MapType<PuzzleLeaderboardRowModel, PuzzleLeaderboardRow>(),
  MapType<PuzzleLeaderboardModel, PuzzleLeaderboard>(),
  MapType<PuzzleHubModel, PuzzleHub>(
    fields: [Field('serverNow', custom: PuzzlesMapper.hubServerNow)],
  ),
], converters: _puzzleConverters)
class PuzzlesMapper extends $PuzzlesMapper {
  static DateTime servedAt(PuzzleServeModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.servedAt);

  static DateTime serverNow(PuzzleSessionModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.serverNow);

  static DateTime? startsAt(PuzzleSessionModel model) =>
      _millis(model.startsAt);

  static DateTime? deadlineAt(PuzzleSessionModel model) {
    final deadline = model.deadlineAt;

    return deadline == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(deadline);
  }

  static bool isFinished(PuzzlePlayerModel model) => model.finished ?? false;

  static PuzzlePayoutStatus payoutStatus(PuzzlePlayerModel model) =>
      decodePuzzlePayoutStatus(model.payoutStatus);

  static DateTime openedAt(PuzzleOpenSeatModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.openedAt);

  static DateTime? hubServerNow(PuzzleHubModel model) =>
      _millis(model.serverNow);

  static DateTime? _millis(int? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
}

const _puzzleConverters = [
  TypeConverter<PuzzleModelMode, PuzzleMode>(decodePuzzleMode),
  TypeConverter<PuzzleSessionModelStatus, PuzzleSessionStatus>(
    decodePuzzleSessionStatus,
  ),
  TypeConverter<PuzzlePlayerModelOutcome, PuzzlePlayerOutcome>(
    decodePuzzlePlayerOutcome,
  ),
  TypeConverter<PuzzleAttemptModelResult, PuzzleAttemptResult>(
    decodePuzzleAttemptResult,
  ),
  TypeConverter<PuzzleInputKind, PuzzleInputModelKind>(encodePuzzleInputKind),
  TypeConverter<PuzzleClientPlatform, PuzzleClientModelPlatform>(
    encodePuzzleClientPlatform,
  ),
];

PuzzleMode decodePuzzleMode(PuzzleModelMode wire) => switch (wire) {
  .FREE => .free,
  .RUSH => .rush,
  .DUEL => .duel,
  .RACE => .race,
  .TOURNAMENT => .tournament,
  .UNKNOWN => .unknown,
};

PuzzleSessionStatus decodePuzzleSessionStatus(PuzzleSessionModelStatus wire) =>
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

PuzzlePlayerOutcome decodePuzzlePlayerOutcome(PuzzlePlayerModelOutcome wire) =>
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

PuzzleAttemptResult decodePuzzleAttemptResult(PuzzleAttemptModelResult wire) =>
    switch (wire) {
      .PENDING => .pending,
      .SOLVED => .solved,
      .FAILED => .failed,
      .TIMED_OUT => .timedOut,
      .SKIPPED => .skipped,
      .UNKNOWN => .unknown,
    };

PuzzlePayoutStatus decodePuzzlePayoutStatus(PuzzlePayoutModelStatus? wire) =>
    switch (wire) {
      .NONE => .none,
      .UNDER_REVIEW => .underReview,
      .CREDITED => .credited,
      .REFUSED => .refused,
      .UNKNOWN || null => .legacy,
    };

/// The one mapping that travels outward — the mode the player picked.
PuzzleModelMode encodePuzzleMode(PuzzleMode mode) => switch (mode) {
  .free => .FREE,
  .rush => .RUSH,
  .duel => .DUEL,
  .race => .RACE,
  .tournament => .TOURNAMENT,
  .unknown => .UNKNOWN,
};

PuzzleInputModelKind encodePuzzleInputKind(PuzzleInputKind kind) =>
    switch (kind) {
      .drag => .drag,
      .tap => .tap,
      .keyboard => .keyboard,
      .unknown => .unknown,
    };

PuzzleClientModelPlatform encodePuzzleClientPlatform(
  PuzzleClientPlatform platform,
) => switch (platform) {
  .web => .web,
  .android => .android,
  .ios => .ios,
  .macos => .macos,
  .windows => .windows,
  .linux => .linux,
};

PuzzleMoveTelemetryModel puzzleMoveTelemetryToModel(
  PuzzleMoveTelemetry source,
) => PuzzlesMapper().convert<PuzzleMoveTelemetry, PuzzleMoveTelemetryModel>(
  source,
);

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

PuzzleDemo puzzleDemoModelToEntity(PuzzleDemoModel source) =>
    PuzzlesMapper().convert<PuzzleDemoModel, PuzzleDemo>(source);

PuzzleHub puzzleHubModelToEntity(PuzzleHubModel source) =>
    PuzzlesMapper().convert<PuzzleHubModel, PuzzleHub>(source);

/// Folds a broadcast scoreboard into the session already on screen.
///
/// Written by hand rather than mapped: the broadcast is deliberately a *partial*
/// view — it carries no position and no per-viewer payout — so a field-by-field
/// mapper would blank exactly the parts only the REST response knows.
///
/// The viewer is matched by nickname, which is what the broadcast identifies
/// players by; everything the viewer alone knows (their current puzzle, their
/// combo, their outcome) is carried over untouched.
PuzzleSession puzzleStompModelToSession(
  PuzzleSessionStompModel update,
  PuzzleSession current,
) {
  final you = current.you;

  return current.copyWith(
    status: decodePuzzleSessionStatus(update.status),
    serverNow: DateTime.fromMillisecondsSinceEpoch(update.serverNow),
    startsAt: update.startsAt == null
        ? current.startsAt
        : DateTime.fromMillisecondsSinceEpoch(update.startsAt!),
    deadlineAt: update.deadlineAt == null
        ? current.deadlineAt
        : DateTime.fromMillisecondsSinceEpoch(update.deadlineAt!),
    players: update.players.map((player) {
      final isYou = you != null && player.nickname == you.nickname;
      final known = current.players
          .where((p) => p.nickname == player.nickname)
          .firstOrNull;

      return PuzzlePlayer(
        nickname: player.nickname,
        avatarUrl: player.avatarUrl,
        score: player.score,
        solved: player.solved,
        misses: player.misses,
        combo: isYou ? you.combo : 0,
        outcome: isYou ? you.outcome : PuzzlePlayerOutcome.pending,
        payout: isYou ? you.payout : 0,
        isYou: isYou,
        place: isYou ? you.place : null,
        // An older server's broadcast names neither; keep what the REST
        // session said rather than blanking the badge on the first frame.
        rating: player.rating ?? known?.rating,
        title: player.title ?? known?.title,
        isFinished: player.finished ?? known?.isFinished ?? false,
        // Per viewer, like the payout it describes, so never on a broadcast.
        payoutStatus: isYou ? you.payoutStatus : .legacy,
      );
    }).toList(),
  );
}
