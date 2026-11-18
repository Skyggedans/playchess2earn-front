import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

part 'tournaments.freezed.dart';

/// Lifecycle of an arena tournament.
///
/// [finishing] is the window after the clock runs out in which boards already
/// in flight are allowed to play out — cutting a game short because the arena
/// clock hit zero would void a result the players earned.
enum TournamentStatus {
  scheduled,
  running,
  finishing,
  completed,
  canceled,

  /// A state this build predates. Rendered neutrally rather than crashing.
  unknown;

  bool get isTerminal => this == completed || this == canceled;

  bool get isLive => this == running || this == finishing;

  /// Whether entry is structurally possible. Late join has its own deadline on
  /// top of this — see [Tournament.lateJoinUntil].
  bool get acceptsEntries => this == scheduled || this == running;
}

/// Who can find a tournament.
enum TournamentVisibility {
  public,
  private,
  unknown;

  bool get isPrivate => this == private;
}

/// Who runs a tournament — the lobby's "Tournament from" filter.
enum TournamentSource { platform, community, club, unknown }

/// How a tournament's prize pool is funded.
enum TournamentPrizeModel {
  /// Points and rating only.
  free,

  /// The organizer deposited a guaranteed prize fund; entry is free.
  funded,

  /// The pool is built from entry fees.
  paidEntry,

  unknown;

  bool get hasMoney => this == funded || this == paidEntry;

  bool get chargesEntry => this == paidEntry;
}

/// Fair-play recording required of players during tournament games.
///
/// [full] is the wire's `REQUIRED` — named for the label the design uses, and
/// because `required` is a Dart modifier.
enum TournamentRecordingMode {
  off,
  optional,
  full,
  unknown;

  bool get recordsGames => this == optional || this == full;
}

/// A registered player's standing inside one tournament.
enum TournamentPlayerStatus {
  registered,
  paused,
  withdrawn,
  unknown;

  bool get isPairable => this == registered;
}

/// Which entry condition a requirement result is about.
///
/// The server sends the key and the raw numbers; the label and the fix hint
/// come from this app's translations, so the two cannot drift apart.
enum TournamentRequirementKey {
  minGames,
  ratingRange,
  minReputation,
  clubMember,
  recordingConsent,
  balance,
  accountNotLocked,
  reputationBand,
  unknown,
}

/// One row of the lobby schedule.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentCard with _$TournamentCard {
  const factory TournamentCard({
    required String id,
    required String name,
    required String slug,
    required TournamentVisibility visibility,
    required TournamentStatus status,
    required TournamentSource source,
    required GameVariant variant,
    required GameSpeedClass speed,
    required int timeBaseMs,
    required int timeIncrementMs,
    required DateTime startsAt,
    required DateTime endsAt,
    required int durationMins,
    required int playerCount,
    required int maxPlayers,
    required TournamentPrizeModel prizeModel,
    required double entryFee,
    required double prizePool,
    required List<double> prizes,
    required int minReputation,
    required TournamentRecordingMode recordingMode,
    required bool isRated,
    required bool isJoined,
    required DateTime serverNow,

    /// Whether the viewer asked to be reminded without entering. Independent of
    /// [isJoined] — an entrant is reminded either way, so the two are not
    /// alternatives.
    @Default(false) bool isReminded,

    /// Whether this is an event for junior players.
    @Default(false) bool isYouth,

    /// What the row is called: casual, rated or youth.
    @Default(EventClass.unknown) EventClass eventClass,
    int? ratingMin,
    int? ratingMax,
    String? sponsorName,
    String? sponsorAccent,

    /// Set only for a registered brand, so the row can link to its page.
    String? sponsorSlug,
  }) = _TournamentCard;

  const TournamentCard._();

  bool get isSponsored => sponsorName != null;

  /// Where the row sits relative to the server's clock, not the device's.
  bool get isRunningNow => status.isLive;

  bool get hasEnded => status.isTerminal;
}

/// One page of the lobby schedule.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentPage with _$TournamentPage {
  const factory TournamentPage({
    required List<TournamentCard> items,
    required int total,
    required int page,
    required int size,
  }) = _TournamentPage;
}

/// One `(speed, time control)` bucket inside a calendar day.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentDayBucket with _$TournamentDayBucket {
  const factory TournamentDayBucket({
    required GameSpeedClass speed,
    required int timeBaseMs,
    required int timeIncrementMs,
    required int count,
  }) = _TournamentDayBucket;
}

/// One day of the month calendar — also a week-timeline column head.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentDay with _$TournamentDay {
  const factory TournamentDay({
    required DateTime date,
    required int total,
    required List<TournamentDayBucket> bySpeed,
    required bool isJoined,
    required bool isSponsored,
  }) = _TournamentDay;
}

@Freezed(fromJson: false, toJson: false)
abstract class TournamentOrganizer with _$TournamentOrganizer {
  const factory TournamentOrganizer({
    required String nickname,
    String? avatarUrl,
  }) = _TournamentOrganizer;
}

/// One paying place in the prize ladder.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentPrizePlace with _$TournamentPrizePlace {
  const factory TournamentPrizePlace({
    required int place,
    required double amount,
    required double sponsorBoost,
    required bool isPaid,
    String? winnerNickname,
  }) = _TournamentPrizePlace;

  const TournamentPrizePlace._();

  /// The amount before the sponsor's contribution — the struck-through figure.
  double get base => amount - sponsorBoost;

  bool get isBoosted => sponsorBoost > 0;
}

/// The money side of a tournament.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentPrizePool with _$TournamentPrizePool {
  const factory TournamentPrizePool({
    required TournamentPrizeModel model,
    required double pool,
    required double entryFee,
    required int rakeBps,
    required List<TournamentPrizePlace> places,
    required double sponsorBoost,
    required bool isEscrowed,
    required bool isPaidOut,
  }) = _TournamentPrizePool;

  const TournamentPrizePool._();

  /// How many places pay — the prize-zone divider in the standings.
  int get paidPlaces => places.length;
}

/// The viewer's own standing.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentMe with _$TournamentMe {
  const factory TournamentMe({
    required bool isJoined,
    required int points,
    required int gamesPlayed,
    required bool isOnFire,
    required double prize,
    TournamentPlayerStatus? status,

    /// Placement by rating, before the arena has scored anything.
    int? seed,

    /// Real standing once play has begun.
    int? rank,

    /// Points still needed to reach the last paying place. Null when nothing
    /// pays, or when the viewer is already in the zone — the server reads it
    /// off the cut-off row, because a guess here costs somebody a prize.
    int? pointsToPrizeZone,

    /// Places gained since your last finished game — positive is upward. Null
    /// before the tournament starts and before your first game finishes, when
    /// there is no previous position to have moved from.
    int? rankDelta,

    /// A percentage the server estimates, not a probability it knows: your own
    /// pace so far, projected onto the time left, against the points between
    /// you and the paying places. Null outside a running arena, or when the
    /// tournament pays nobody.
    int? prizeChance,

    /// The same estimate with the next game already won — the question the
    /// design asks, because it is the one a player can act on.
    int? prizeChanceIfWin,
  }) = _TournamentMe;
}

/// Everything the tournament page needs for its header, timeline and CTA.
@Freezed(fromJson: false, toJson: false)
abstract class Tournament with _$Tournament {
  const factory Tournament({
    required String id,
    required String name,
    required String slug,
    required TournamentVisibility visibility,
    required TournamentStatus status,
    required TournamentSource source,
    required TournamentOrganizer organizer,
    required GameVariant variant,
    required GameSpeedClass speed,
    required int timeBaseMs,
    required int timeIncrementMs,
    required DateTime startsAt,
    required DateTime endsAt,
    required int durationMins,
    required int playerCount,
    required int maxPlayers,
    required int minPlayers,
    required int boardsLive,
    required bool isRated,
    required bool allowsVoice,
    required TournamentRecordingMode recordingMode,
    required bool isClubOnly,
    required int minGamesPlayed,
    required int minReputation,
    required TournamentPrizePool prize,
    required DateTime serverNow,
    DateTime? lateJoinUntil,
    int? ratingMin,
    int? ratingMax,
    String? sponsorName,
    String? sponsorLogoUrl,
    String? sponsorAccent,

    /// Set only for a registered brand, so the header can link to its page.
    String? sponsorSlug,

    /// The brand's own words, read as they stand today — a blurb is prose,
    /// not the mark the event ran under. Null for a credit-only sponsor.
    String? sponsorAbout,

    /// Present only for the organizer, so they can share the private link.
    String? inviteToken,
    TournamentMe? me,

    /// Whether this is an event for junior players.
    @Default(false) bool isYouth,

    /// What the event is called: casual, rated or youth.
    @Default(EventClass.unknown) EventClass eventClass,

    /// People with the arena chat open when the page was read. The live frame
    /// carries it too, so the header stays current once the socket is up.
    @Default(0) int chatOnline,
  }) = _Tournament;

  const Tournament._();

  bool get isSponsored => sponsorName != null;

  bool get isFull => playerCount >= maxPlayers;

  /// Whether the viewer is registered and has not withdrawn.
  bool get isJoined => me?.isJoined ?? false;

  /// Time to the start, measured against the server's clock — never the
  /// device's, which a player can move.
  Duration get untilStart => startsAt.difference(serverNow);

  Duration get untilEnd => endsAt.difference(serverNow);

  /// Whether a late entrant would still be admitted by the clock.
  bool get isLateJoinOpen {
    if (status != .running) return false;

    final deadline = lateJoinUntil;

    return deadline == null || serverNow.isBefore(deadline);
  }
}

/// One row of the standings table.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentStanding with _$TournamentStanding {
  const factory TournamentStanding({
    required int rank,
    required int userId,
    required String nickname,
    required int rating,
    required int reputation,
    required int points,
    required int gamesPlayed,
    required bool isOnFire,

    /// Points scored per finished game, in play order. Ragged across players —
    /// an arena field does not play the same number of games.
    required List<int> lastScores,
    required double prize,
    required bool isMe,

    /// Whether the viewer already follows this player. Resolved server-side for
    /// the whole page — the row used to hard-code false, so the heart was drawn
    /// empty for people you were already following.
    @Default(false) bool isFollowing,
    String? avatarUrl,
    int? place,

    /// GM/IM/FM… as the player's proven lichess or chess.com account reports
    /// it. Absent for anyone who has not linked one.
    String? title,
  }) = _TournamentStanding;

  const TournamentStanding._();

  bool get isInPrizeZone => prize > 0;
}

@Freezed(fromJson: false, toJson: false)
abstract class TournamentStandingsPage with _$TournamentStandingsPage {
  const factory TournamentStandingsPage({
    required List<TournamentStanding> items,
    required int total,
    required int page,
    required int size,
    required int paidPlaces,
    required DateTime serverNow,
  }) = _TournamentStandingsPage;
}

/// One entry condition and the raw numbers behind the verdict.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentRequirement with _$TournamentRequirement {
  const factory TournamentRequirement({
    required TournamentRequirementKey key,
    required bool isMet,
    int? current,
    int? atLeast,
    int? atMost,
  }) = _TournamentRequirement;
}

@Freezed(fromJson: false, toJson: false)
abstract class TournamentEligibility with _$TournamentEligibility {
  const factory TournamentEligibility({
    required bool isEligible,
    required bool isJoined,
    required bool isLateJoinOpen,
    required bool isFull,
    required List<TournamentRequirement> requirements,
  }) = _TournamentEligibility;

  const TournamentEligibility._();

  /// How many conditions still stand between the viewer and the Join button.
  int get remaining => requirements.where((it) => !it.isMet).length;
}

/// What one player is told about their own arena.
enum TournamentUserEventKind {
  /// A board is open and waiting.
  paired,

  /// The player's standing moved.
  rank,

  /// The tournament paid out.
  settled,

  unknown,
}

/// The live scoreboard, as it arrives over the wire.
///
/// A partial view by design: it carries what is safe to fan out to a public
/// topic, and is folded into the REST snapshot rather than replacing it.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentLiveStandings with _$TournamentLiveStandings {
  const factory TournamentLiveStandings({
    required String id,
    required TournamentStatus status,
    required DateTime serverNow,
    required DateTime startsAt,
    required DateTime endsAt,
    required int playerCount,
    required int boardsLive,

    /// Monotonic per tournament, so a frame that arrives out of order can be
    /// dropped rather than rendering a standing that has been undone.
    required int version,
    required List<TournamentLiveStanding> standings,
    @Default(0) int chatOnline,
  }) = _TournamentLiveStandings;
}

@Freezed(fromJson: false, toJson: false)
abstract class TournamentLiveStanding with _$TournamentLiveStanding {
  const factory TournamentLiveStanding({
    required int rank,
    required int userId,
    required String nickname,
    required int rating,
    required int points,
    required int gamesPlayed,
    required bool isOnFire,
    required List<int> lastScores,
    String? avatarUrl,
  }) = _TournamentLiveStanding;
}

/// One event on the player's own tournament channel.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentUserEvent with _$TournamentUserEvent {
  const factory TournamentUserEvent({
    required String tournamentId,
    required TournamentUserEventKind kind,
    required DateTime serverNow,
    String? gameId,
    int? boardNumber,
    String? colour,
    int? rank,
    int? points,
    bool? isOnFire,
    double? prize,
  }) = _TournamentUserEvent;

  const TournamentUserEvent._();

  bool get isWhite => colour == 'WHITE';
}

/// One player on a live board.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentBoardPlayer with _$TournamentBoardPlayer {
  const factory TournamentBoardPlayer({
    required int userId,
    required String nickname,
    required int rating,
    required int points,
    String? avatarUrl,

    /// Where they stand in this tournament, which is why anyone is watching.
    int? rank,

    /// GM / IM / FM … from a proven lichess or chess.com link; null for an
    /// untitled player.
    String? title,

    /// The public 0–100 trust score the standings draw as a pill. Null from a
    /// server older than EG-776, which never sent it.
    int? reputation,
  }) = _TournamentBoardPlayer;
}

/// One board the arena has in play.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentBoard with _$TournamentBoard {
  const factory TournamentBoard({
    required String gameId,
    required int boardNumber,
    required TournamentBoardPlayer white,
    required TournamentBoardPlayer black,
    required DateTime startedAt,
    required bool isFinished,

    /// Both clocks as they stood at [lastMoveAt]. Deliberately not decremented
    /// to "now" by the server — that number is stale before it is read — so the
    /// side to move is counted down here instead.
    @Default(0) int whiteTimeMs,
    @Default(0) int blackTimeMs,

    /// How many people are on this board right now.
    @Default(0) int watchers,
    String? fen,

    /// Whose move it is, or null when no clock is running.
    GameSide? turn,
    DateTime? lastMoveAt,
  }) = _TournamentBoard;

  const TournamentBoard._();

  /// [whiteTimeMs] and [blackTimeMs] with the time since the last move taken
  /// off whichever side is to move.
  Duration remainingFor(GameSide side, DateTime now) {
    final stored = side == .white ? whiteTimeMs : blackTimeMs;
    final since = turn == side && lastMoveAt != null
        ? now.difference(lastMoveAt!).inMilliseconds
        : 0;

    return Duration(milliseconds: (stored - since).clamp(0, stored));
  }
}

/// One row of the tournament leaderboard.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentLeaderRow with _$TournamentLeaderRow {
  const factory TournamentLeaderRow({
    required int rank,
    required int userId,
    required String nickname,
    required int rating,
    required int tournaments,
    required int points,
    required int wins,
    required double earned,
    String? avatarUrl,

    /// GM/IM/FM… from the player's proven lichess or chess.com link.
    String? title,

    /// How far the rating has moved over the last month. Only present when a
    /// speed is selected — across every category at once there is no answer to
    /// "since when, in what".
    int? ratingDelta,
  }) = _TournamentLeaderRow;
}

/// One speed's slice of a player's own tournament record.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentSpeedRecord with _$TournamentSpeedRecord {
  const factory TournamentSpeedRecord({
    required GameSpeedClass speed,
    required int tournaments,
    required int points,
    required int wins,
    required double earned,

    /// Median points per event, and median placement as a share of the field —
    /// 3rd of 100 is 3%, 10th of 1000 is 1%, so events of very different size
    /// compare. Lower is better on the rank one. Null until the player has a
    /// settled placement in this speed.
    double? pointsAvg,
    double? rankAvgPct,
  }) = _TournamentSpeedRecord;
}

/// A player's tournament record, per speed and in total.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentRecord with _$TournamentRecord {
  const factory TournamentRecord({
    required String nickname,
    required int tournaments,
    required int points,
    required int wins,
    required double earned,
    required List<TournamentSpeedRecord> bySpeed,

    /// The same two medians as [TournamentSpeedRecord], across every speed.
    double? pointsAvg,
    double? rankAvgPct,
  }) = _TournamentRecord;

  const TournamentRecord._();

  bool get hasPlayed => tournaments > 0;
}

/// The lobby's filter bar, as one value.
///
/// [from] and [to] are absolute instants the client computed from its own
/// timezone — the server does no timezone arithmetic, which is what lets Day,
/// Week and Month share a single query.
///
/// Freezed rather than a plain class because this is a Riverpod family key:
/// without value equality every rebuild would mint a new provider and refetch
/// the same window forever.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentScheduleFilter with _$TournamentScheduleFilter {
  const factory TournamentScheduleFilter({
    required DateTime from,
    required DateTime to,
    GameVariant? variant,
    GameSpeedClass? speed,
    TournamentSource? source,
    TournamentPrizeModel? prizeModel,
    int? minDurationMins,
    int? maxDurationMins,
    String? query,
    @Default(false) bool isJoinedOnly,
    @Default(0) int page,
    @Default(50) int size,
  }) = _TournamentScheduleFilter;
}

/// What the create wizard must not guess.
///
/// The rake and the split are server configuration, not fields on the create
/// payload, and [isPaidEnabled] is the same switch the server applies before
/// silently downgrading a money tournament to a free one. Before this the
/// wizard hard-coded 12% and showed a prize fund the server would have thrown
/// away.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentConfig with _$TournamentConfig {
  const factory TournamentConfig({
    required bool isPaidEnabled,
    required int rakeBps,
    required List<int> splitBps,
    required double minEntryFee,
    required double maxEntryFee,
    required double maxPrizeFund,
    required int minDurationMins,
    required int maxDurationMins,
    required int minPlayers,
    required int maxPlayers,

    /// The rating window a field may be gated by — the slider's ends.
    required int ratingMin,
    required int ratingMax,

    /// The reputation levels a field may be gated by, lowest first — the
    /// chips, in that order.
    required List<int> reputationLevels,
  }) = _TournamentConfig;

  const TournamentConfig._();

  /// The rake as a percentage, for the copy that names it.
  double get rakePercent => rakeBps / 100;

  /// The split as whole percents, best place first — "50 / 30 / 20".
  List<int> get splitPercents => splitBps.map((bps) => bps ~/ 100).toList();

  /// What the form draws before the config has answered: the server's own
  /// defaults, so the first frame and the settled one agree in the usual case.
  static const TournamentConfig fallback = TournamentConfig(
    isPaidEnabled: false,
    rakeBps: 1200,
    splitBps: [5000, 3000, 2000],
    minEntryFee: 1,
    maxEntryFee: 500,
    maxPrizeFund: 100000,
    minDurationMins: 10,
    maxDurationMins: 480,
    minPlayers: 2,
    maxPlayers: 1000,
    ratingMin: 600,
    ratingMax: 2800,
    reputationLevels: [0, 50, 80],
  );
}

/// The create wizard's draft, as the domain sees it.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentDraft with _$TournamentDraft {
  const factory TournamentDraft({
    required String name,
    @Default(TournamentVisibility.public) TournamentVisibility visibility,
    @Default(GameVariant.classic) GameVariant variant,

    /// Whether the games are on a clock at all. The DTO has always accepted
    /// either value; the mapper used to hard-code LIMITED, so an unlimited
    /// tournament was unreachable from the wizard.
    @Default(GameTimeLimit.limited) GameTimeLimit timeLimit,
    @Default(180000) int timeBaseMs,
    @Default(0) int timeIncrementMs,
    required DateTime startsAt,
    @Default(60) int durationMins,
    @Default(100) int maxPlayers,
    @Default(2) int minPlayers,
    @Default(0) int minGamesPlayed,
    @Default(0) int minReputation,
    @Default(false) bool isClubOnly,
    @Default(true) bool allowsVoice,

    /// Whether the event is for junior players. Only brands carried for all
    /// ages may sponsor it, and its campaign may pay no money missions.
    @Default(false) bool isYouth,
    @Default(TournamentRecordingMode.off) TournamentRecordingMode recordingMode,
    @Default(TournamentPrizeModel.free) TournamentPrizeModel prizeModel,
    @Default(0) double entryFee,
    @Default(<double>[]) List<double> prizeFund,
    @Default(0) double sponsorAmount,
    int? lateJoinMins,
    int? ratingMin,
    int? ratingMax,

    /// The registered brand funding this event.
    ///
    /// Null with a [sponsorName] set is the credit-only case: an organizer
    /// thanking a brand that has no account here. It can never carry money —
    /// prize money needs somebody to charge, and a string is not somebody.
    int? sponsorId,
    String? sponsorName,
    String? sponsorLogoUrl,
    String? sponsorAccent,

    /// The brand's campaign this event is funded from, when it runs one.
    ///
    /// Only meaningful with [sponsorId] set. The server refuses a campaign that
    /// is not that brand's or is not running, rather than funding outside it —
    /// money quietly booked against no plan is money the brand cannot
    /// reconcile.
    int? campaignId,
  }) = _TournamentDraft;

  const TournamentDraft._();

  /// What the **organizer** pays now.
  ///
  /// The guaranteed fund, and nothing else once a registered brand is
  /// attached: that contribution is escrowed against the brand's billing
  /// member, not the organizer. The credit-only path — a free-text sponsor
  /// with no account — forces the amount to zero, so it adds nothing either.
  double get deposit => prizeModel == .funded
      ? prizeFund.fold<double>(0, (sum, amount) => sum + amount)
      : 0;

  /// What the brand is being asked for. Zero unless one is attached.
  double get sponsorDeposit => sponsorId == null ? 0 : sponsorAmount;

  /// The one figure the CTA shows — what creating locks in escrow across both
  /// holds; [deposit] and [sponsorDeposit] say who pays which part.
  double get escrowTotal => deposit + sponsorDeposit;

  /// The pool a full field would build, less the platform fee. An estimate the
  /// wizard shows; the server recomputes it from the real field.
  double projectedPool(int rakeBps) => prizeModel == .paidEntry
      ? entryFee * maxPlayers * (10000 - rakeBps) / 10000
      : deposit;
}

/// What a sponsor's placement on one tournament is reaching.
///
/// Public on purpose: every figure here is one that anybody watching the arena
/// can already count for themselves, and none of them identifies a person.
@Freezed(fromJson: false, toJson: false)
abstract class TournamentReach with _$TournamentReach {
  const factory TournamentReach({
    /// Distinct devices that opened the page today.
    required int pageViewsToday,

    /// The most boards ever open at once. Someone watching three counts three
    /// times — this is attention on the arena, not a headcount of people.
    required int peakViewers,
    required int viewersNow,
    required int chatOnline,
    required int playerCount,
    required int boardsLive,

    /// The pool as it currently stands, not what was paid out.
    required double moneyInPlay,
  }) = _TournamentReach;
}
