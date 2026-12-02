// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/event_class_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'tournaments.freezed.dart';
part 'tournaments.g.dart';

/// Mirrors the backend `TournamentStatus`.
///
/// [UNKNOWN] is client-only, as everywhere else on the wire: the server may
/// reach a state this build predates, and a lobby that throws on decode is
/// worse than one that renders a row it cannot label.
enum TournamentModelStatus {
  SCHEDULED,
  RUNNING,
  FINISHING,
  COMPLETED,
  CANCELED,
  UNKNOWN,
}

/// Mirrors the backend `TournamentVisibility`.
enum TournamentModelVisibility { PUBLIC, PRIVATE, UNKNOWN }

/// Mirrors the backend `TournamentSource`.
enum TournamentModelSource { PLATFORM, COMMUNITY, CLUB, UNKNOWN }

/// Mirrors the backend `TournamentPrizeModel`.
enum TournamentModelPrizeModel { FREE, FUNDED, PAID_ENTRY, UNKNOWN }

/// Mirrors the backend `TournamentRecordingMode`.
enum TournamentModelRecordingMode { OFF, OPTIONAL, REQUIRED, UNKNOWN }

/// Mirrors the backend `TournamentPlayerStatus`.
enum TournamentModelPlayerStatus { REGISTERED, PAUSED, WITHDRAWN, UNKNOWN }

/// Mirrors the backend `TournamentRequirementKey`.
///
/// The wire carries the key and the raw numbers; the label and the fix hint are
/// this app's translations, so the two can never drift across a release.
enum TournamentModelRequirementKey {
  MIN_GAMES,
  RATING_RANGE,
  MIN_REPUTATION,
  CLUB_MEMBER,
  RECORDING_CONSENT,
  BALANCE,
  ACCOUNT_NOT_LOCKED,
  REPUTATION_BAND,
  UNKNOWN,
}

/// Wire model for one row of the lobby schedule.
@Freezed(copyWith: false, equal: false)
abstract class TournamentCardModel with _$TournamentCardModel {
  const factory TournamentCardModel({
    required String id,
    required String name,
    required String slug,
    @JsonKey(unknownEnumValue: TournamentModelVisibility.UNKNOWN)
    required TournamentModelVisibility visibility,
    @JsonKey(unknownEnumValue: TournamentModelStatus.UNKNOWN)
    required TournamentModelStatus status,
    @JsonKey(unknownEnumValue: TournamentModelSource.UNKNOWN)
    required TournamentModelSource source,
    required GameModelVariant variant,
    required GameModelSpeed speed,
    required int timeBaseMs,
    required int timeIncrementMs,
    required int startsAt,
    required int endsAt,
    required int durationMins,
    required int playerCount,
    required int maxPlayers,
    @JsonKey(unknownEnumValue: TournamentModelPrizeModel.UNKNOWN)
    required TournamentModelPrizeModel prizeModel,
    required double entryFee,
    required double prizePool,
    required List<double> prizes,
    required int minReputation,
    @JsonKey(unknownEnumValue: TournamentModelRecordingMode.UNKNOWN)
    required TournamentModelRecordingMode recordingMode,
    required bool rated,
    required bool joined,
    required int serverNow,
    @Default(false) bool reminded,
    @Default(false) bool youth,
    @JsonKey(unknownEnumValue: EventClassModel.UNKNOWN)
    @Default(EventClassModel.UNKNOWN)
    EventClassModel eventClass,
    int? ratingMin,
    int? ratingMax,
    String? sponsorName,
    String? sponsorAccent,
    String? sponsorSlug,
  }) = _TournamentCardModel;

  factory TournamentCardModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentCardModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentPageModel with _$TournamentPageModel {
  const factory TournamentPageModel({
    required List<TournamentCardModel> items,
    required int total,
    required int page,
    required int size,
  }) = _TournamentPageModel;

  factory TournamentPageModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentPageModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentDayBucketModel with _$TournamentDayBucketModel {
  const factory TournamentDayBucketModel({
    required GameModelSpeed speed,
    required int timeBaseMs,
    required int timeIncrementMs,
    required int count,
  }) = _TournamentDayBucketModel;

  factory TournamentDayBucketModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentDayBucketModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentDayModel with _$TournamentDayModel {
  const factory TournamentDayModel({
    required String date,
    required int total,
    required List<TournamentDayBucketModel> bySpeed,
    required bool joined,
    required bool sponsored,
  }) = _TournamentDayModel;

  factory TournamentDayModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentDayModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentOrganizerModel with _$TournamentOrganizerModel {
  const factory TournamentOrganizerModel({
    required String nickname,
    String? avatarUrl,
  }) = _TournamentOrganizerModel;

  factory TournamentOrganizerModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentOrganizerModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentPrizePlaceModel with _$TournamentPrizePlaceModel {
  const factory TournamentPrizePlaceModel({
    required int place,
    required double amount,
    required double sponsorBoost,
    required bool paid,
    String? winnerNickname,
  }) = _TournamentPrizePlaceModel;

  factory TournamentPrizePlaceModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentPrizePlaceModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentPrizePoolModel with _$TournamentPrizePoolModel {
  const factory TournamentPrizePoolModel({
    @JsonKey(unknownEnumValue: TournamentModelPrizeModel.UNKNOWN)
    required TournamentModelPrizeModel model,
    required double pool,
    required double entryFee,
    required int rakeBps,
    required List<TournamentPrizePlaceModel> places,
    required double sponsorBoost,
    required bool escrowed,
    required bool paidOut,
  }) = _TournamentPrizePoolModel;

  factory TournamentPrizePoolModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentPrizePoolModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentMeModel with _$TournamentMeModel {
  const factory TournamentMeModel({
    required bool joined,
    required int points,
    required int gamesPlayed,
    required bool onFire,
    required double prize,
    @JsonKey(unknownEnumValue: TournamentModelPlayerStatus.UNKNOWN)
    TournamentModelPlayerStatus? status,
    int? seed,
    int? rank,
    int? pointsToPrizeZone,
    int? rankDelta,
    int? prizeChance,
    int? prizeChanceIfWin,
  }) = _TournamentMeModel;

  factory TournamentMeModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentMeModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentDetailModel with _$TournamentDetailModel {
  const factory TournamentDetailModel({
    required String id,
    required String name,
    required String slug,
    @JsonKey(unknownEnumValue: TournamentModelVisibility.UNKNOWN)
    required TournamentModelVisibility visibility,
    @JsonKey(unknownEnumValue: TournamentModelStatus.UNKNOWN)
    required TournamentModelStatus status,
    @JsonKey(unknownEnumValue: TournamentModelSource.UNKNOWN)
    required TournamentModelSource source,
    required TournamentOrganizerModel organizer,
    required GameModelVariant variant,
    required GameModelSpeed speed,
    required int timeBaseMs,
    required int timeIncrementMs,
    required int startsAt,
    required int endsAt,
    required int durationMins,
    required int playerCount,
    required int maxPlayers,
    required int minPlayers,
    required int boardsLive,
    required bool rated,
    required bool allowVoice,
    @JsonKey(unknownEnumValue: TournamentModelRecordingMode.UNKNOWN)
    required TournamentModelRecordingMode recordingMode,
    required bool clubOnly,
    required int minGamesPlayed,
    required int minReputation,
    required TournamentPrizePoolModel prize,
    required int serverNow,
    int? lateJoinUntil,
    int? ratingMin,
    int? ratingMax,
    String? sponsorName,
    String? sponsorLogoUrl,
    String? sponsorAccent,
    String? sponsorSlug,
    String? sponsorAbout,
    String? inviteToken,
    TournamentMeModel? me,
    @Default(0) int chatOnline,
    @Default(false) bool youth,
    @JsonKey(unknownEnumValue: EventClassModel.UNKNOWN)
    @Default(EventClassModel.UNKNOWN)
    EventClassModel eventClass,
  }) = _TournamentDetailModel;

  factory TournamentDetailModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentDetailModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentStandingModel with _$TournamentStandingModel {
  const factory TournamentStandingModel({
    required int rank,
    required int userId,
    required String nickname,
    required int rating,
    required int reputation,
    required int points,
    required int gamesPlayed,
    required bool onFire,
    required List<int> lastScores,
    required double prize,
    required bool me,
    @Default(false) bool following,
    String? avatarUrl,
    int? place,
    String? title,
  }) = _TournamentStandingModel;

  factory TournamentStandingModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentStandingModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentStandingsPageModel
    with _$TournamentStandingsPageModel {
  const factory TournamentStandingsPageModel({
    required List<TournamentStandingModel> items,
    required int total,
    required int page,
    required int size,
    required int paidPlaces,
    required int serverNow,
  }) = _TournamentStandingsPageModel;

  factory TournamentStandingsPageModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentStandingsPageModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentRequirementModel with _$TournamentRequirementModel {
  const factory TournamentRequirementModel({
    @JsonKey(unknownEnumValue: TournamentModelRequirementKey.UNKNOWN)
    required TournamentModelRequirementKey key,
    required bool met,
    int? current,
    int? atLeast,
    int? atMost,
  }) = _TournamentRequirementModel;

  factory TournamentRequirementModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentRequirementModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentEligibilityModel with _$TournamentEligibilityModel {
  const factory TournamentEligibilityModel({
    required bool eligible,
    required bool joined,
    required bool lateJoinOpen,
    required bool full,
    required List<TournamentRequirementModel> requirements,
  }) = _TournamentEligibilityModel;

  factory TournamentEligibilityModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentEligibilityModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TournamentByCodeModel with _$TournamentByCodeModel {
  const factory TournamentByCodeModel({required String id}) =
      _TournamentByCodeModel;

  factory TournamentByCodeModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentByCodeModelFromJson(json);
}

/// The create wizard's payload.
///
/// Only intent travels: the server derives the speed bucket, the end time, the
/// pot, and whether a money model is available at all.
@Freezed(copyWith: false, equal: false)
abstract class TournamentCreateModel with _$TournamentCreateModel {
  const factory TournamentCreateModel({
    required String name,
    required TournamentModelVisibility visibility,
    required GameModelVariant variant,
    required GameModelTimeLimit timeLimit,
    required int timeBaseMs,
    required int timeIncrementMs,
    required int startsAt,
    required int durationMins,
    required int maxPlayers,
    required int minPlayers,
    required int minGamesPlayed,
    required int minReputation,
    required bool clubOnly,
    required bool allowVoice,
    required TournamentModelRecordingMode recordingMode,
    required TournamentModelPrizeModel prizeModel,
    required double entryFee,
    required List<double> prizeFund,
    required double sponsorAmount,
    @Default(false) bool youth,
    int? sponsorId,
    int? campaignId,
    int? lateJoinMins,
    int? ratingMin,
    int? ratingMax,
    String? sponsorName,
    String? sponsorLogoUrl,
    String? sponsorAccent,
  }) = _TournamentCreateModel;

  factory TournamentCreateModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentCreateModelFromJson(json);
}

/// Join payload; the token is required only for a private tournament.
@Freezed(copyWith: false, equal: false)
abstract class TournamentJoinModel with _$TournamentJoinModel {
  const factory TournamentJoinModel({String? inviteToken}) =
      _TournamentJoinModel;

  factory TournamentJoinModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentJoinModelFromJson(json);
}

/// Mirrors the backend `TournamentUserStompDto.Kind`.
enum TournamentModelUserEventKind { PAIRED, RANK, SETTLED, UNKNOWN }

/// One row of the live scoreboard as it arrives on `/topic/tournament/{id}`.
@Freezed(copyWith: false, equal: false)
abstract class TournamentStandingsRowStompModel
    with _$TournamentStandingsRowStompModel {
  const factory TournamentStandingsRowStompModel({
    required int rank,
    required int userId,
    required String nickname,
    required int rating,
    required int points,
    required int gamesPlayed,
    required bool onFire,
    required List<int> lastScores,
    String? avatarUrl,
  }) = _TournamentStandingsRowStompModel;

  factory TournamentStandingsRowStompModel.fromJson(
    Map<String, dynamic> json,
  ) => _$TournamentStandingsRowStompModelFromJson(json);
}

/// The live scoreboard.
///
/// Public data only — the topic is watchable by a guest, which is why the
/// viewer's own prize and pairing arrive on [TournamentUserStompModel] instead.
@Freezed(copyWith: false, equal: false)
abstract class TournamentStandingsStompModel
    with _$TournamentStandingsStompModel {
  const factory TournamentStandingsStompModel({
    required String id,
    @JsonKey(unknownEnumValue: TournamentModelStatus.UNKNOWN)
    required TournamentModelStatus status,
    required int serverNow,
    required int startsAt,
    required int endsAt,
    required int playerCount,
    required int boardsLive,
    required int version,
    required List<TournamentStandingsRowStompModel> standings,
    @Default(0) int chatOnline,
  }) = _TournamentStandingsStompModel;

  factory TournamentStandingsStompModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentStandingsStompModelFromJson(json);
}

/// What one player is told about their own arena.
@Freezed(copyWith: false, equal: false)
abstract class TournamentUserStompModel with _$TournamentUserStompModel {
  const factory TournamentUserStompModel({
    required String tournamentId,
    @JsonKey(unknownEnumValue: TournamentModelUserEventKind.UNKNOWN)
    required TournamentModelUserEventKind kind,
    required int serverNow,
    String? gameId,
    int? boardNumber,
    String? colour,
    int? rank,
    int? points,
    bool? onFire,
    double? prize,
  }) = _TournamentUserStompModel;

  factory TournamentUserStompModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentUserStompModelFromJson(json);
}

/// Mirrors the backend `BoardVotePick`.
enum TournamentModelBoardVotePick { WHITE, DRAW, BLACK, UNKNOWN }

/// The crowd's "who wins?" counts on one board.
///
/// The same shape answers the REST read, the vote and the topic; only the
/// first two fill [mine], and only for a signed-in viewer who has picked.
@Freezed(copyWith: false, equal: false)
abstract class BoardVoteTallyModel with _$BoardVoteTallyModel {
  const factory BoardVoteTallyModel({
    required String gameId,
    @Default(0) int white,
    @Default(0) int draw,
    @Default(0) int black,
    @JsonKey(unknownEnumValue: TournamentModelBoardVotePick.UNKNOWN)
    TournamentModelBoardVotePick? mine,
  }) = _BoardVoteTallyModel;

  factory BoardVoteTallyModel.fromJson(Map<String, dynamic> json) =>
      _$BoardVoteTallyModelFromJson(json);
}

/// One player on a live board.
@Freezed(copyWith: false, equal: false)
abstract class TournamentBoardPlayerModel with _$TournamentBoardPlayerModel {
  const factory TournamentBoardPlayerModel({
    required int userId,
    required String nickname,
    required int rating,
    required int points,
    String? avatarUrl,
    int? rank,
    String? title,
    int? reputation,
  }) = _TournamentBoardPlayerModel;

  factory TournamentBoardPlayerModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentBoardPlayerModelFromJson(json);
}

/// One board the arena has in play.
@Freezed(copyWith: false, equal: false)
abstract class TournamentBoardModel with _$TournamentBoardModel {
  const factory TournamentBoardModel({
    required String gameId,
    required int boardNumber,
    required TournamentBoardPlayerModel white,
    required TournamentBoardPlayerModel black,
    required int startedAt,
    required bool isFinished,
    @Default(0) int whiteTimeMs,
    @Default(0) int blackTimeMs,
    @Default(0) int watchers,
    String? fen,
    GameModelSide? turn,
    int? lastMoveAt,
  }) = _TournamentBoardModel;

  factory TournamentBoardModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentBoardModelFromJson(json);
}

/// One row of the tournament leaderboard.
@Freezed(copyWith: false, equal: false)
abstract class TournamentLeaderRowModel with _$TournamentLeaderRowModel {
  const factory TournamentLeaderRowModel({
    required int rank,
    required int userId,
    required String nickname,
    required int rating,
    required int tournaments,
    required int points,
    required int wins,
    required double earned,
    String? avatarUrl,
    String? title,
    int? ratingDelta,
  }) = _TournamentLeaderRowModel;

  factory TournamentLeaderRowModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentLeaderRowModelFromJson(json);
}

/// One speed's slice of a player's own tournament record.
@Freezed(copyWith: false, equal: false)
abstract class TournamentSpeedRecordModel with _$TournamentSpeedRecordModel {
  const factory TournamentSpeedRecordModel({
    required GameModelSpeed speed,
    required int tournaments,
    required int points,
    required int wins,
    required double earned,
    double? pointsAvg,
    double? rankAvgPct,
  }) = _TournamentSpeedRecordModel;

  factory TournamentSpeedRecordModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentSpeedRecordModelFromJson(json);
}

/// The server-owned terms of creating a tournament.
@Freezed(copyWith: false, equal: false)
abstract class TournamentConfigModel with _$TournamentConfigModel {
  const factory TournamentConfigModel({
    required bool paidEnabled,
    required int rakeBps,
    required List<int> splitBps,
    required double minEntryFee,
    required double maxEntryFee,
    required double maxPrizeFund,
    required int minDurationMins,
    required int maxDurationMins,
    required int minPlayers,
    required int maxPlayers,
    // Defaulted, not required: a server that predates the gates still
    // answers, and the form draws the window it always drew.
    @Default(600) int ratingMin,
    @Default(2800) int ratingMax,
    @Default([0, 50, 80]) List<int> reputationLevels,
  }) = _TournamentConfigModel;

  factory TournamentConfigModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentConfigModelFromJson(json);
}

/// A player's tournament record, per speed and in total.
@Freezed(copyWith: false, equal: false)
abstract class TournamentRecordModel with _$TournamentRecordModel {
  const factory TournamentRecordModel({
    required String nickname,
    required int tournaments,
    required int points,
    required int wins,
    required double earned,
    required List<TournamentSpeedRecordModel> bySpeed,
    double? pointsAvg,
    double? rankAvgPct,
  }) = _TournamentRecordModel;

  factory TournamentRecordModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentRecordModelFromJson(json);
}

/// What a sponsor's placement on one tournament is reaching.
@Freezed(copyWith: false, equal: false)
abstract class TournamentReachModel with _$TournamentReachModel {
  const factory TournamentReachModel({
    required int pageViewsToday,
    required int peakViewers,
    required int viewersNow,
    required int chatOnline,
    required int playerCount,
    required int boardsLive,
    required double moneyInPlay,
  }) = _TournamentReachModel;

  factory TournamentReachModel.fromJson(Map<String, dynamic> json) =>
      _$TournamentReachModelFromJson(json);
}
