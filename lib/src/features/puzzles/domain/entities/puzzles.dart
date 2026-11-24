import 'package:freezed_annotation/freezed_annotation.dart';

part 'puzzles.freezed.dart';

/// How a puzzle session is played and paid for.
enum PuzzleMode {
  free,
  rush,
  duel,
  race,
  tournament,

  /// A mode this build predates. Hidden rather than rendered as a broken card.
  unknown;

  bool get isPaid => this != free && this != unknown;

  /// Whether the mode fills seats before it starts — and so has a shared
  /// scoreboard to subscribe to.
  bool get isMatched => this == duel || this == race || this == tournament;
}

/// Lifecycle of a session.
enum PuzzleSessionStatus {
  matching,
  countdown,
  running,
  finished,
  settled,
  canceled,
  abandoned,
  unknown;

  bool get isLive => this == matching || this == countdown || this == running;

  bool get isOver => this == finished || this == settled;
}

/// How one participant's session ended.
enum PuzzlePlayerOutcome {
  pending,
  won,
  lost,
  cashedOut,
  placed,
  forfeited,
  refunded,
  unknown;

  bool get isPaying => this == won || this == cashedOut || this == placed;
}

/// Where a paid payout stands in its fair-play review (EG-824).
enum PuzzlePayoutStatus {
  /// Nothing to pay.
  none,

  /// Won, and held until the review clears it.
  underReview,

  /// Cleared and on the balance.
  credited,

  /// Withheld: the review confirmed cheating, and a Tribunal case is open.
  refused,

  /// A server that names no state, or one this build predates — shown as a
  /// payout always was.
  legacy,
}

/// How one served puzzle ended.
enum PuzzleAttemptResult { pending, solved, failed, timedOut, skipped, unknown }

/// One puzzle as the solver sees it — never with its solution.
@Freezed(fromJson: false, toJson: false)
abstract class PuzzleServe with _$PuzzleServe {
  const factory PuzzleServe({
    required int ordinal,
    required String fen,
    required String sideToMove,
    required int rating,
    required int moveCount,
    required int ply,
    required DateTime servedAt,
    String? theme,
  }) = _PuzzleServe;
}

/// One mode's terms, and whether the server will let it be entered.
@Freezed(fromJson: false, toJson: false)
abstract class PuzzleModeInfo with _$PuzzleModeInfo {
  const factory PuzzleModeInfo({
    required PuzzleMode key,
    required int seats,
    required List<double> stakes,
    required int rakeBps,
    required bool isAvailable,
    @Default(false) bool isPopular,
    int? durationSecs,
    int? targetSolves,
    int? multiplierBps,

    /// The server's pot split, in basis points per paid place, best place
    /// first; null when the mode ranks no field or the server did not say.
    List<int>? splitBps,
  }) = _PuzzleModeInfo;
}

@Freezed(fromJson: false, toJson: false)
abstract class PuzzlePlayer with _$PuzzlePlayer {
  const factory PuzzlePlayer({
    required String nickname,
    required int score,
    required int solved,
    required int misses,
    required int combo,
    required PuzzlePlayerOutcome outcome,
    required double payout,
    required bool isYou,
    String? avatarUrl,
    int? place,

    /// The player's puzzle rating, or null when the server did not say.
    int? rating,

    /// The verified title (GM, IM, FM…), or null for none.
    String? title,

    /// Whether this player's run is over while the session may still be on:
    /// a tournament player who finished early has a frozen score and no more
    /// moves (EG-778). False from a server that predates the flag.
    @Default(false) bool isFinished,

    /// Where this player's payout stands in its fair-play review (EG-824).
    @Default(PuzzlePayoutStatus.legacy) PuzzlePayoutStatus payoutStatus,
  }) = _PuzzlePlayer;
}

/// The whole state of a session for the viewer, and the reconnect snapshot.
@Freezed(fromJson: false, toJson: false)
abstract class PuzzleSession with _$PuzzleSession {
  const factory PuzzleSession({
    required String id,
    required PuzzleMode mode,
    required PuzzleSessionStatus status,
    required double stake,
    required double pot,
    required int seats,
    required DateTime serverNow,
    required List<PuzzlePlayer> players,

    /// When play actually begins. A matched session opens a few seconds ahead so
    /// both clients run the same countdown off the same server stamp.
    DateTime? startsAt,
    int? targetSolves,
    int? maxMisses,
    DateTime? deadlineAt,
    PuzzleServe? current,
    int? ratingDelta,

    /// The shares the podium is paid, as [PuzzleModeInfo.splitBps].
    List<int>? splitBps,
  }) = _PuzzleSession;

  const PuzzleSession._();

  PuzzlePlayer? get you => players.where((p) => p.isYou).firstOrNull;

  /// Whether the viewer stops through their own finish rather than by ending
  /// the session: a running tournament they are still playing (EG-781).
  bool get isFinishable =>
      mode == .tournament && status == .running && !(you?.isFinished ?? false);

  /// Whether the countdown is still running, measured against the server's own
  /// clock rather than the device's.
  bool get isCountingDown {
    final starts = startsAt;

    return starts != null && starts.isAfter(serverNow);
  }

  /// How long until play begins.
  Duration get untilStart {
    final starts = startsAt;

    if (starts == null) return Duration.zero;

    final left = starts.difference(serverNow);

    return left.isNegative ? Duration.zero : left;
  }

  /// Players ranked the way the server settles: score, then solves, then who
  /// got there first.
  List<PuzzlePlayer> get standings => [...players]
    ..sort((a, b) {
      final byScore = b.score.compareTo(a.score);

      return byScore != 0 ? byScore : b.solved.compareTo(a.solved);
    });

  /// How long is left on the clock, measured from the server's own `serverNow`
  /// rather than the device's — a wrong device clock must not change the game.
  Duration? get remaining {
    final deadline = deadlineAt;

    if (deadline == null) return null;

    final left = deadline.difference(serverNow);

    return left.isNegative ? Duration.zero : left;
  }
}

@Freezed(fromJson: false, toJson: false)
abstract class PuzzleMoveResult with _$PuzzleMoveResult {
  const factory PuzzleMoveResult({
    required bool isCorrect,
    required bool isSolved,
    required PuzzleAttemptResult result,
    required int points,
    required int score,
    required int solvedCount,
    required int misses,
    required int combo,
    String? replyUci,
    String? fen,
    String? theme,
    PuzzleServe? next,
    PuzzleSession? session,
  }) = _PuzzleMoveResult;
}

/// How the solver's move was made on the board.
enum PuzzleInputKind { drag, tap, keyboard, unknown }

/// The kind of client a move was made on.
enum PuzzleClientPlatform { web, android, ios, macos, windows, linux }

/// What the client saw between a paid position being shown and the move made
/// on it (EG-821) — fair-play evidence the server keeps with the attempt and
/// never scores alone.
///
/// Counts only: no keystrokes, no screen content, nothing about any other app.
@Freezed(fromJson: false, toJson: false)
abstract class PuzzleMoveTelemetry with _$PuzzleMoveTelemetry {
  const factory PuzzleMoveTelemetry({
    /// How often the window or app lost focus.
    required int blurCount,

    /// How long the page or app was hidden, in milliseconds.
    required int hiddenMs,

    /// Presses, moves and releases of a pointer on the board.
    required int pointerEvents,

    /// Whether a mouse hovered the board before the move.
    required bool hasHoveredBeforeMove,
    required PuzzleInputKind inputKind,

    /// Whether the browser says it is driven by automation
    /// (`navigator.webdriver`); always false outside a browser.
    required bool isWebdriver,
    required PuzzleClientPlatform platform,
  }) = _PuzzleMoveTelemetry;
}

@Freezed(fromJson: false, toJson: false)
abstract class PuzzleHint with _$PuzzleHint {
  const factory PuzzleHint({
    required String fromSquare,
    required int pointsFactorBps,
  }) = _PuzzleHint;
}

@Freezed(fromJson: false, toJson: false)
abstract class PuzzleStats with _$PuzzleStats {
  const factory PuzzleStats({
    required int rating,
    required int solved,
    required int winRatePercent,
    required int dayStreak,
    required int bestStreak,
    required double netEarned,
  }) = _PuzzleStats;
}

@Freezed(fromJson: false, toJson: false)
abstract class PuzzleLeaderboardRow with _$PuzzleLeaderboardRow {
  const factory PuzzleLeaderboardRow({
    required int rank,
    required String nickname,
    required int solved,
    required double earned,
    String? avatarUrl,
    String? title,
  }) = _PuzzleLeaderboardRow;
}

@Freezed(fromJson: false, toJson: false)
abstract class PuzzleLeaderboard with _$PuzzleLeaderboard {
  const factory PuzzleLeaderboard({
    required List<PuzzleLeaderboardRow> top,
    PuzzleLeaderboardRow? you,
  }) = _PuzzleLeaderboard;
}

/// One easy puzzle for the marketing page, solution included.
@Freezed(fromJson: false, toJson: false)
abstract class PuzzleDemo with _$PuzzleDemo {
  const factory PuzzleDemo({
    required String fen,
    required String sideToMove,
    required List<String> solutionUci,
    required int rating,
    String? theme,
  }) = _PuzzleDemo;
}

/// The player waiting at an open table.
///
/// [title] is the verified one only: [rating] is the puzzle rating, and a
/// chess-rating tier shown beside it would lie.
@Freezed(fromJson: false, toJson: false)
abstract class PuzzleOpenSeatPlayer with _$PuzzleOpenSeatPlayer {
  const factory PuzzleOpenSeatPlayer({
    required String nickname,
    required int rating,
    String? avatarUrl,
    String? title,
  }) = _PuzzleOpenSeatPlayer;
}

/// One open table in the live-now strip — a real table with a real player
/// waiting at it, not a mode×stake bucket.
@Freezed(fromJson: false, toJson: false)
abstract class PuzzleOpenSeat with _$PuzzleOpenSeat {
  const factory PuzzleOpenSeat({
    required String tableId,
    required PuzzleMode mode,
    required double stake,
    required double pot,
    required int seats,
    required int seatsTaken,

    /// When the table opened. How long it has waited is [PuzzleHub.serverNow]
    /// minus this, never the device clock minus this.
    required DateTime openedAt,
    required PuzzleOpenSeatPlayer player,
  }) = _PuzzleOpenSeat;
}

/// Everything the hub screen needs, in one round trip.
@Freezed(fromJson: false, toJson: false)
abstract class PuzzleHub with _$PuzzleHub {
  const factory PuzzleHub({
    required int rating,
    required int dayStreak,
    required double earned7d,
    required bool isFreeAvailable,
    required List<PuzzleModeInfo> modes,
    required PuzzleStats stats,
    required PuzzleLeaderboard leaderboard,
    @Default([]) List<PuzzleOpenSeat> openSeats,

    /// The server's clock when the hub was assembled — what an open seat's
    /// wait is measured against. Null from a backend that predates it.
    DateTime? serverNow,
    String? resumableSessionId,
  }) = _PuzzleHub;
}
