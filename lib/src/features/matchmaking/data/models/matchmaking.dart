// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'matchmaking.freezed.dart';
part 'matchmaking.g.dart';

Map<String, dynamic> serializeMatchmakingSearchRequest(
  MatchmakingSearchRequest value,
) => value.toJson();

MatchmakingStateModel deserializeMatchmakingStateModel(
  Map<String, dynamic> json,
) => MatchmakingStateModel.fromJson(json);

MatchmakingPoolStatsModel deserializeMatchmakingPoolStatsModel(
  Map<String, dynamic> json,
) => MatchmakingPoolStatsModel.fromJson(json);

/// Mirrors the backend `MatchmakingPhase`.
///
/// [UNKNOWN] is client-only: a build that predates a new phase should fall back
/// to "not searching" rather than throw on decode and strand the player on a
/// blank screen.
enum MatchmakingModelPhase {
  IDLE,
  SEARCHING,
  PROPOSED,
  AWAITING_OPPONENT,
  MATCHED,
  UNKNOWN,
}

/// The terms a search runs on. Travels outward only.
///
/// [screenCapable] is the searcher's declaration for a recorded search, set by
/// the repository after mapping: true when this browser can share a whole
/// screen. An unrecorded search leaves it null, and the body omits it.
@Freezed(copyWith: true, equal: false, fromJson: false, toJson: true)
abstract class MatchmakingSearchRequest with _$MatchmakingSearchRequest {
  const factory MatchmakingSearchRequest({
    required double bet,
    required GameModelVariant variant,
    required GameModelTimeLimit timeLimit,
    required GameModelSideSelection side,
    @Default(0) int time,
    @Default(0) int timeIncrement,
    @Default(false) bool recordable,
    @JsonKey(includeIfNull: false) bool? screenCapable,
  }) = _MatchmakingSearchRequest;
}

/// The same shape read back, so a restored state can repopulate the screen.
@Freezed(copyWith: false, equal: false)
abstract class MatchmakingCriteriaModel with _$MatchmakingCriteriaModel {
  const factory MatchmakingCriteriaModel({
    required double bet,
    required GameModelVariant variant,
    required GameModelTimeLimit timeLimit,
    required GameModelSideSelection side,
    @Default(0) int time,
    @Default(0) int timeIncrement,
    @Default(false) bool recordable,
  }) = _MatchmakingCriteriaModel;

  factory MatchmakingCriteriaModel.fromJson(Map<String, dynamic> json) =>
      _$MatchmakingCriteriaModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class MatchmakingPairingModel with _$MatchmakingPairingModel {
  const factory MatchmakingPairingModel({
    required String id,
    required UserModel opponent,
    required int opponentRating,
    required int yourRating,
    required double bet,
    required double payout,

    /// Epoch millis. The countdown bar renders from the server's deadline
    /// rather than a local timer, so a slow round trip cannot leave the two
    /// players counting down to different instants.
    required int expiresAt,
    @Default(false) bool youAccepted,
    @Default(false) bool opponentAccepted,

    /// How wide the accept window is, in seconds — the denominator of the bar.
    /// Absent from an older server, in which case the bar falls back to the
    /// default the two sides used to agree on by coincidence.
    int? windowSeconds,
  }) = _MatchmakingPairingModel;

  factory MatchmakingPairingModel.fromJson(Map<String, dynamic> json) =>
      _$MatchmakingPairingModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class MatchmakingPoolStatsModel with _$MatchmakingPoolStatsModel {
  const factory MatchmakingPoolStatsModel({
    @Default(0) int searching,
    int? averageWaitSeconds,
  }) = _MatchmakingPoolStatsModel;

  factory MatchmakingPoolStatsModel.fromJson(Map<String, dynamic> json) =>
      _$MatchmakingPoolStatsModelFromJson(json);
}

/// The whole pre-game state, as both the REST responses and the push carry it.
@Freezed(copyWith: false, equal: false)
abstract class MatchmakingStateModel with _$MatchmakingStateModel {
  const factory MatchmakingStateModel({
    @JsonKey(unknownEnumValue: MatchmakingModelPhase.UNKNOWN)
    required MatchmakingModelPhase phase,
    MatchmakingCriteriaModel? criteria,
    MatchmakingPairingModel? pairing,
    String? gameId,
    MatchmakingPoolStatsModel? pool,
  }) = _MatchmakingStateModel;

  factory MatchmakingStateModel.fromJson(Map<String, dynamic> json) =>
      _$MatchmakingStateModelFromJson(json);
}
