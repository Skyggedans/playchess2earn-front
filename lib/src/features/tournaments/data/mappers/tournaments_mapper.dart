import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/event_class_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/event_class_converter.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/data/models/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'tournaments_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<TournamentCardModel, TournamentCard>(
    fields: [
      Field('startsAt', custom: TournamentsMapper.cardStartsAt),
      Field('endsAt', custom: TournamentsMapper.cardEndsAt),
      Field('serverNow', custom: TournamentsMapper.cardServerNow),
      Field('isRated', from: 'rated'),
      Field('isJoined', from: 'joined'),
      Field('isReminded', from: 'reminded'),
      Field('isYouth', from: 'youth'),
    ],
  ),
  MapType<TournamentPageModel, TournamentPage>(),
  MapType<TournamentConfigModel, TournamentConfig>(
    fields: [Field('isPaidEnabled', from: 'paidEnabled')],
  ),
  MapType<TournamentDayBucketModel, TournamentDayBucket>(),
  MapType<TournamentDayModel, TournamentDay>(
    fields: [
      Field('date', custom: TournamentsMapper.dayDate),
      Field('isJoined', from: 'joined'),
      Field('isSponsored', from: 'sponsored'),
    ],
  ),
  MapType<TournamentOrganizerModel, TournamentOrganizer>(),
  MapType<TournamentPrizePlaceModel, TournamentPrizePlace>(
    fields: [Field('isPaid', from: 'paid')],
  ),
  MapType<TournamentPrizePoolModel, TournamentPrizePool>(
    fields: [
      Field('isEscrowed', from: 'escrowed'),
      Field('isPaidOut', from: 'paidOut'),
    ],
  ),
  MapType<TournamentMeModel, TournamentMe>(
    fields: [
      Field('isJoined', from: 'joined'),
      Field('isOnFire', from: 'onFire'),
    ],
  ),
  MapType<TournamentDetailModel, Tournament>(
    fields: [
      Field('startsAt', custom: TournamentsMapper.detailStartsAt),
      Field('endsAt', custom: TournamentsMapper.detailEndsAt),
      Field('serverNow', custom: TournamentsMapper.detailServerNow),
      Field('lateJoinUntil', custom: TournamentsMapper.detailLateJoinUntil),
      Field('isRated', from: 'rated'),
      Field('allowsVoice', from: 'allowVoice'),
      Field('isClubOnly', from: 'clubOnly'),
      Field('isYouth', from: 'youth'),
    ],
  ),
  MapType<TournamentStandingModel, TournamentStanding>(
    fields: [
      Field('isFollowing', from: 'following'),
      Field('isOnFire', from: 'onFire'),
      Field('isMe', from: 'me'),
    ],
  ),
  MapType<TournamentStandingsPageModel, TournamentStandingsPage>(
    fields: [Field('serverNow', custom: TournamentsMapper.standingsServerNow)],
  ),
  MapType<TournamentRequirementModel, TournamentRequirement>(
    fields: [Field('isMet', from: 'met')],
  ),
  MapType<TournamentStandingsRowStompModel, TournamentLiveStanding>(
    fields: [Field('isOnFire', from: 'onFire')],
  ),
  MapType<TournamentStandingsStompModel, TournamentLiveStandings>(
    fields: [
      Field('serverNow', custom: TournamentsMapper.liveServerNow),
      Field('startsAt', custom: TournamentsMapper.liveStartsAt),
      Field('endsAt', custom: TournamentsMapper.liveEndsAt),
    ],
  ),
  MapType<TournamentUserStompModel, TournamentUserEvent>(
    fields: [
      Field('serverNow', custom: TournamentsMapper.userEventServerNow),
      Field('isOnFire', from: 'onFire'),
    ],
  ),
  MapType<TournamentBoardPlayerModel, TournamentBoardPlayer>(),
  MapType<TournamentBoardModel, TournamentBoard>(
    fields: [
      Field('startedAt', custom: TournamentsMapper.boardStartedAt),
      Field('lastMoveAt', custom: TournamentsMapper.boardLastMoveAt),
    ],
  ),
  MapType<BoardVoteTallyModel, BoardVoteTally>(
    fields: [Field('mine', custom: TournamentsMapper.voteMine)],
  ),
  MapType<TournamentLeaderRowModel, TournamentLeaderRow>(),
  MapType<TournamentReachModel, TournamentReach>(),
  MapType<TournamentSpeedRecordModel, TournamentSpeedRecord>(),
  MapType<TournamentRecordModel, TournamentRecord>(),
  MapType<TournamentEligibilityModel, TournamentEligibility>(
    fields: [
      Field('isEligible', from: 'eligible'),
      Field('isJoined', from: 'joined'),
      Field('isLateJoinOpen', from: 'lateJoinOpen'),
      Field('isFull', from: 'full'),
    ],
  ),
], converters: _tournamentConverters)
class TournamentsMapper extends $TournamentsMapper {
  static DateTime cardStartsAt(TournamentCardModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.startsAt);

  static DateTime cardEndsAt(TournamentCardModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.endsAt);

  static DateTime cardServerNow(TournamentCardModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.serverNow);

  static DateTime detailStartsAt(TournamentDetailModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.startsAt);

  static DateTime detailEndsAt(TournamentDetailModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.endsAt);

  static DateTime detailServerNow(TournamentDetailModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.serverNow);

  static DateTime? detailLateJoinUntil(TournamentDetailModel model) {
    final at = model.lateJoinUntil;

    return at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
  }

  static DateTime standingsServerNow(TournamentStandingsPageModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.serverNow);

  static DateTime boardStartedAt(TournamentBoardModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.startedAt);

  /// Null when no move has landed yet — the clocks are then untouched, so
  /// there is nothing to count down from.
  static DateTime? boardLastMoveAt(TournamentBoardModel model) {
    final at = model.lastMoveAt;

    return at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
  }

  static DateTime liveServerNow(TournamentStandingsStompModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.serverNow);

  static DateTime liveStartsAt(TournamentStandingsStompModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.startsAt);

  static DateTime liveEndsAt(TournamentStandingsStompModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.endsAt);

  static DateTime userEventServerNow(TournamentUserStompModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.serverNow);

  /// A pick this build does not know is no pick: drawn as one of the three it
  /// is not, it would tick a side the viewer never chose.
  static BoardVotePick? voteMine(BoardVoteTallyModel model) =>
      switch (model.mine) {
        .WHITE => .white,
        .DRAW => .draw,
        .BLACK => .black,
        .UNKNOWN || null => null,
      };

  /// The calendar's day key is an ISO local date in UTC — the server does no
  /// timezone arithmetic, so the client parses it as UTC and re-buckets itself.
  static DateTime dayDate(TournamentDayModel model) =>
      DateTime.parse('${model.date}T00:00:00Z');
}

const _tournamentConverters = [
  TypeConverter<EventClassModel, EventClass>(decodeEventClass),
  TypeConverter<GameModelVariant, GameVariant>(decodeGameVariant),
  TypeConverter<GameModelSpeed, GameSpeedClass>(decodeGameSpeed),
  TypeConverter<GameModelSide, GameSide>(decodeGameSide),
  TypeConverter<TournamentModelStatus, TournamentStatus>(
    decodeTournamentStatus,
  ),
  TypeConverter<TournamentModelVisibility, TournamentVisibility>(
    decodeTournamentVisibility,
  ),
  TypeConverter<TournamentModelSource, TournamentSource>(
    decodeTournamentSource,
  ),
  TypeConverter<TournamentModelPrizeModel, TournamentPrizeModel>(
    decodeTournamentPrizeModel,
  ),
  TypeConverter<TournamentModelRecordingMode, TournamentRecordingMode>(
    decodeTournamentRecordingMode,
  ),
  TypeConverter<TournamentModelPlayerStatus, TournamentPlayerStatus>(
    decodeTournamentPlayerStatus,
  ),
  TypeConverter<TournamentModelRequirementKey, TournamentRequirementKey>(
    decodeTournamentRequirementKey,
  ),
  TypeConverter<TournamentModelUserEventKind, TournamentUserEventKind>(
    decodeTournamentUserEventKind,
  ),
];

TournamentUserEventKind decodeTournamentUserEventKind(
  TournamentModelUserEventKind wire,
) => switch (wire) {
  .PAIRED => .paired,
  .RANK => .rank,
  .SETTLED => .settled,
  .UNKNOWN => .unknown,
};

TournamentStatus decodeTournamentStatus(TournamentModelStatus wire) =>
    switch (wire) {
      .SCHEDULED => .scheduled,
      .RUNNING => .running,
      .FINISHING => .finishing,
      .COMPLETED => .completed,
      .CANCELED => .canceled,
      .UNKNOWN => .unknown,
    };

TournamentVisibility decodeTournamentVisibility(
  TournamentModelVisibility wire,
) => switch (wire) {
  .PUBLIC => .public,
  .PRIVATE => .private,
  .UNKNOWN => .unknown,
};

TournamentSource decodeTournamentSource(TournamentModelSource wire) =>
    switch (wire) {
      .PLATFORM => .platform,
      .COMMUNITY => .community,
      .CLUB => .club,
      .UNKNOWN => .unknown,
    };

TournamentPrizeModel decodeTournamentPrizeModel(
  TournamentModelPrizeModel wire,
) => switch (wire) {
  .FREE => .free,
  .FUNDED => .funded,
  .PAID_ENTRY => .paidEntry,
  .UNKNOWN => .unknown,
};

TournamentRecordingMode decodeTournamentRecordingMode(
  TournamentModelRecordingMode wire,
) => switch (wire) {
  .OFF => .off,
  .OPTIONAL => .optional,
  .REQUIRED => .full,
  .UNKNOWN => .unknown,
};

TournamentPlayerStatus decodeTournamentPlayerStatus(
  TournamentModelPlayerStatus wire,
) => switch (wire) {
  .REGISTERED => .registered,
  .PAUSED => .paused,
  .WITHDRAWN => .withdrawn,
  .UNKNOWN => .unknown,
};

TournamentRequirementKey decodeTournamentRequirementKey(
  TournamentModelRequirementKey wire,
) => switch (wire) {
  .MIN_GAMES => .minGames,
  .RATING_RANGE => .ratingRange,
  .MIN_REPUTATION => .minReputation,
  .CLUB_MEMBER => .clubMember,
  .RECORDING_CONSENT => .recordingConsent,
  .BALANCE => .balance,
  .ACCOUNT_NOT_LOCKED => .accountNotLocked,
  .REPUTATION_BAND => .reputationBand,
  .UNKNOWN => .unknown,
};

// ---- outward: the only mappings that travel to the server ----

TournamentModelVisibility encodeTournamentVisibility(
  TournamentVisibility visibility,
) => switch (visibility) {
  .public || .unknown => .PUBLIC,
  .private => .PRIVATE,
};

TournamentModelPrizeModel encodeTournamentPrizeModel(
  TournamentPrizeModel model,
) => switch (model) {
  .free || .unknown => .FREE,
  .funded => .FUNDED,
  .paidEntry => .PAID_ENTRY,
};

TournamentModelRecordingMode encodeTournamentRecordingMode(
  TournamentRecordingMode mode,
) => switch (mode) {
  .off || .unknown => .OFF,
  .optional => .OPTIONAL,
  .full => .REQUIRED,
};

/// Null-tolerant forms for the lobby's optional filters — an unset dropdown
/// must leave the query param off rather than send a default.
TournamentModelSource? encodeTournamentSourceOrNull(TournamentSource? source) =>
    switch (source) {
      null || .unknown => null,
      .platform => .PLATFORM,
      .community => .COMMUNITY,
      .club => .CLUB,
    };

TournamentModelPrizeModel? encodeTournamentPrizeModelOrNull(
  TournamentPrizeModel? model,
) => switch (model) {
  null || .unknown => null,
  .free => .FREE,
  .funded => .FUNDED,
  .paidEntry => .PAID_ENTRY,
};

/// The wizard's draft as the server expects it.
///
/// Hand-written rather than generated because this is where intent is
/// translated into terms: the start time becomes absolute epoch millis (the
/// client owns the timezone), and sponsor fields are dropped wholesale unless a
/// brand was actually named, so a half-filled sponsorship step cannot escrow
/// money for a sponsor that does not exist.
GameModelTimeLimit _timeLimitToModel(GameTimeLimit source) => switch (source) {
  .limited => .LIMITED,
  .unlimited => .UNLIMITED,
};

TournamentCreateModel tournamentDraftToModel(TournamentDraft draft) {
  final hasSponsor = draft.sponsorName?.trim().isNotEmpty ?? false;
  final brandId = draft.sponsorId;

  return TournamentCreateModel(
    name: draft.name.trim(),
    visibility: encodeTournamentVisibility(draft.visibility),
    variant: draft.variant.toModel(),
    timeLimit: _timeLimitToModel(draft.timeLimit),
    timeBaseMs: draft.timeBaseMs,
    timeIncrementMs: draft.timeIncrementMs,
    startsAt: draft.startsAt.millisecondsSinceEpoch,
    durationMins: draft.durationMins,
    maxPlayers: draft.maxPlayers,
    minPlayers: draft.minPlayers,
    lateJoinMins: draft.lateJoinMins,
    minGamesPlayed: draft.minGamesPlayed,
    minReputation: draft.minReputation,
    ratingMin: draft.ratingMin,
    ratingMax: draft.ratingMax,
    clubOnly: draft.isClubOnly,
    allowVoice: draft.allowsVoice,
    youth: draft.isYouth,
    recordingMode: encodeTournamentRecordingMode(draft.recordingMode),
    prizeModel: encodeTournamentPrizeModel(draft.prizeModel),
    entryFee: draft.prizeModel == .paidEntry ? draft.entryFee : 0,
    prizeFund: draft.prizeModel == .funded ? draft.prizeFund : const <double>[],
    sponsorId: brandId,
    // The brand kit is snapshotted server-side from the brand itself, so these
    // three are only load-bearing on the credit-only path — an organizer
    // thanking a brand that has no account here.
    sponsorName: hasSponsor ? draft.sponsorName!.trim() : null,
    sponsorLogoUrl: hasSponsor ? draft.sponsorLogoUrl : null,
    sponsorAccent: hasSponsor ? draft.sponsorAccent : null,
    // Prize money needs somebody to charge. Without a registered brand the
    // server refuses a non-zero amount outright, so sending one would turn a
    // credit-only sponsorship into a 400 rather than a thank-you.
    sponsorAmount: brandId == null ? 0 : draft.sponsorAmount,
    // Dropped with the brand, for the same reason: a campaign id with no brand
    // names a plan nobody is being charged against.
    campaignId: brandId == null ? null : draft.campaignId,
  );
}

TournamentPage tournamentPageModelToEntity(TournamentPageModel source) =>
    TournamentsMapper().convert<TournamentPageModel, TournamentPage>(source);

TournamentConfig tournamentConfigModelToEntity(TournamentConfigModel source) =>
    TournamentsMapper().convert<TournamentConfigModel, TournamentConfig>(
      source,
    );

List<TournamentDay> tournamentDaysToEntities(List<TournamentDayModel> source) =>
    TournamentsMapper()
        .convertIterable<TournamentDayModel, TournamentDay>(source)
        .toList();

Tournament tournamentModelToEntity(TournamentDetailModel source) =>
    TournamentsMapper().convert<TournamentDetailModel, Tournament>(source);

TournamentStandingsPage tournamentStandingsModelToEntity(
  TournamentStandingsPageModel source,
) => TournamentsMapper()
    .convert<TournamentStandingsPageModel, TournamentStandingsPage>(source);

List<TournamentBoard> tournamentBoardsToEntities(
  List<TournamentBoardModel> source,
) => TournamentsMapper()
    .convertIterable<TournamentBoardModel, TournamentBoard>(source)
    .toList();

List<TournamentLeaderRow> tournamentLeadersToEntities(
  List<TournamentLeaderRowModel> source,
) => TournamentsMapper()
    .convertIterable<TournamentLeaderRowModel, TournamentLeaderRow>(source)
    .toList();

TournamentReach tournamentReachModelToEntity(TournamentReachModel source) =>
    TournamentsMapper().convert<TournamentReachModel, TournamentReach>(source);

TournamentRecord tournamentRecordModelToEntity(TournamentRecordModel source) =>
    TournamentsMapper().convert<TournamentRecordModel, TournamentRecord>(
      source,
    );

TournamentLiveStandings tournamentStandingsStompToEntity(
  TournamentStandingsStompModel source,
) => TournamentsMapper()
    .convert<TournamentStandingsStompModel, TournamentLiveStandings>(source);

TournamentUserEvent tournamentUserStompToEntity(
  TournamentUserStompModel source,
) => TournamentsMapper().convert<TournamentUserStompModel, TournamentUserEvent>(
  source,
);

TournamentEligibility tournamentEligibilityModelToEntity(
  TournamentEligibilityModel source,
) => TournamentsMapper()
    .convert<TournamentEligibilityModel, TournamentEligibility>(source);

BoardVoteTally boardVoteTallyModelToEntity(BoardVoteTallyModel source) =>
    TournamentsMapper().convert<BoardVoteTallyModel, BoardVoteTally>(source);

List<BoardVoteTally> boardVoteTalliesToEntities(
  List<BoardVoteTallyModel> source,
) => TournamentsMapper()
    .convertIterable<BoardVoteTallyModel, BoardVoteTally>(source)
    .toList();
