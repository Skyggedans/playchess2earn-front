import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/matchmaking_phase.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show GameModelSideSelection, GameModelTimeLimit, GameModelVariant;
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/user_adapter.dart';

import 'matchmaking_mapper.auto_mappr.dart';

/// Wire ↔ domain for the pre-game flow.
///
/// The outbound direction maps the create-game draft straight to a search
/// request: a search runs on exactly the terms the player composed in the form,
/// and deriving them a second time is how the two drift apart.
@AutoMappr([
  MapType<Game, MatchmakingSearchRequest>(),
  MapType<MatchmakingCriteriaModel, MatchmakingCriteria>(),
  MapType<MatchmakingPairingModel, MatchmakingPairing>(
    fields: [
      Field('expiresAt', custom: MatchmakingMapper.expiresAt),
      Field('window', custom: MatchmakingMapper.window),
    ],
  ),
  MapType<MatchmakingPoolStatsModel, MatchmakingPoolStats>(
    fields: [Field('averageWait', custom: MatchmakingMapper.averageWait)],
  ),
  MapType<MatchmakingStateModel, MatchmakingState>(),
], converters: _matchmakingConverters)
class MatchmakingMapper extends $MatchmakingMapper {
  static DateTime expiresAt(MatchmakingPairingModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.expiresAt);

  /// Absent stays absent: the countdown falls back to its own default rather
  /// than to a zero-width bar that would read as an expired offer.
  static Duration? window(MatchmakingPairingModel model) {
    final seconds = model.windowSeconds;

    return seconds == null ? null : Duration(seconds: seconds);
  }

  /// Absent stays absent: a pool that has never paired anyone has no honest
  /// figure to quote, and the screen hides the line rather than showing a zero.
  static Duration? averageWait(MatchmakingPoolStatsModel model) {
    final seconds = model.averageWaitSeconds;

    return seconds == null ? null : Duration(seconds: seconds);
  }
}

const _matchmakingConverters = [
  ...coreConverters,
  TypeConverter<UserModel, User>(decodeRestUser),
  TypeConverter<GameVariant, GameModelVariant>(gameVariantToGameModelMode),
  TypeConverter<GameModelVariant, GameVariant>(gameModelModeToGameVariant),
  TypeConverter<GameTimeLimit, GameModelTimeLimit>(
    gameTimeLimitToMatchmakingTimeLimit,
  ),
  TypeConverter<GameModelTimeLimit, GameTimeLimit>(
    matchmakingTimeLimitToGameTimeLimit,
  ),
  TypeConverter<GameSideSelection, GameModelSideSelection>(
    gameSideToMatchmakingSide,
  ),
  TypeConverter<GameModelSideSelection, GameSideSelection>(
    matchmakingSideToGameSide,
  ),
  TypeConverter<MatchmakingModelPhase, MatchmakingPhase>(
    decodeMatchmakingPhase,
  ),
];

GameModelTimeLimit gameTimeLimitToMatchmakingTimeLimit(GameTimeLimit source) =>
    switch (source) {
      .limited => .LIMITED,
      .unlimited => .UNLIMITED,
    };

GameTimeLimit matchmakingTimeLimitToGameTimeLimit(GameModelTimeLimit source) =>
    switch (source) {
      .LIMITED => .limited,
      .UNLIMITED => .unlimited,
    };

GameModelSideSelection gameSideToMatchmakingSide(GameSideSelection source) =>
    switch (source) {
      .white => .WHITE,
      .black => .BLACK,
      .random => .RANDOM,
    };

GameSideSelection matchmakingSideToGameSide(GameModelSideSelection source) =>
    switch (source) {
      .WHITE => .white,
      .BLACK => .black,
      .RANDOM => .random,
    };

/// A phase this build predates decodes to [MatchmakingPhase.unknown], which the
/// screen treats as "not searching" — better than throwing on a payload from a
/// newer server and stranding the player on a blank page.
MatchmakingPhase decodeMatchmakingPhase(MatchmakingModelPhase wire) =>
    switch (wire) {
      .IDLE => .idle,
      .SEARCHING => .searching,
      .PROPOSED => .proposed,
      .AWAITING_OPPONENT => .awaitingOpponent,
      .MATCHED => .matched,
      .UNKNOWN => .unknown,
    };

MatchmakingSearchRequest gameToMatchmakingSearchRequest(Game source) =>
    MatchmakingMapper().convert<Game, MatchmakingSearchRequest>(source);

MatchmakingState matchmakingStateModelToEntity(MatchmakingStateModel source) =>
    MatchmakingMapper().convert<MatchmakingStateModel, MatchmakingState>(
      source,
    );

MatchmakingPoolStats matchmakingPoolStatsModelToEntity(
  MatchmakingPoolStatsModel source,
) => MatchmakingMapper()
    .convert<MatchmakingPoolStatsModel, MatchmakingPoolStats>(source);
