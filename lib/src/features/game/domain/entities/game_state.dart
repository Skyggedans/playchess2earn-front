import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/entities/position_evaluation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

part 'game_state.freezed.dart';

@Freezed(fromJson: false, toJson: false)
abstract class GameState with _$GameState {
  const factory GameState({
    required DateTime receivedAt,
    String? id,
    String? blackPlayerNickname,
    String? offerNickname,

    /// The standing offer's id, as the last frame named it: present exactly
    /// while an offer stands. An accept or a decline names it back, and the
    /// server refuses one naming another offer — so a late copy of an answer
    /// to an offer since gone never answers the one standing now.
    String? offerId,
    String? whitePlayerNickname,
    GameSide? currentSide,
    GameTimeLimit? gameTime,
    Move? lastMove,
    Game? lobbyGame,
    GameStatus? status,
    GameSide? winnerSide,
    @Default(Duration.zero) Duration whitePlayerTime,
    @Default(Duration.zero) Duration blackPlayerTime,
    @Default(Duration.zero) Duration time,
    @Default(Duration.zero) Duration timeIncrement,
    @Default([]) List<Move> moves,
    @Default(0) int halfMoves,
    @Default(1) int fullMoves,

    /// The series score, one win per decisive round. Null until a frame has
    /// carried it — absent is not the same as nil–nil, and a frame that omits
    /// it must not reset the last one seen.
    int? whitePlayerScore,
    int? blackPlayerScore,
    @Default(0) int currentRoundNumber,
    @Default(false) bool rematchOffered,
    int? whiteRatingDelta,
    int? blackRatingDelta,
    // What the finished game settled for: each side's stake, the rake taken off
    // the winner's credit, and whether balances actually moved. Null for casual
    // games and while the game is still running.
    Money? stakeAmount,
    Money? rakeAmount,
    bool? isSettled,

    /// How the game ended, as a rule rather than as a status, and who chose it
    /// — see [GameConclusionReason]. [concludedBy] is a nickname, set for a
    /// resignation and an accepted draw offer, and on a round voided by a
    /// player's absence for that player; null whenever a rule ended the game
    /// on its own.
    ///
    /// Both are null on games that ended before the server recorded them; the
    /// ending text falls back to reading the status.
    GameConclusionReason? conclusionReason,
    String? concludedBy,

    /// The platform's cut of a decisive result, in basis points — the rate, so
    /// a result can be quoted before it happens ("win by abandonment and this
    /// much lands on your balance").
    int? settlementRakeBps,

    /// How long a disconnected player has before forfeiting. Carried on the
    /// frame so a client that has already lost its connection can still count
    /// down; null when disconnect forfeits are switched off server-side.
    Duration? disconnectGrace,

    /// When the first move now due must be made by, and the window each side
    /// has for it: a round with a clock voids against the side that does not
    /// move in time. Kept from the frame that named it — a frame that omits it
    /// does not wipe it; the ply count says when it no longer applies.
    DateTime? firstMoveDueAt,
    Duration? firstMoveWindow,
    PositionEvaluation? evaluation,
    // Calculated fields
    DateTime? timersUpdatedAt,
    @Default(IListConst([])) IList<Move> history,
    @Default(IMapConst({})) IMap<String, ISet<String>> legalMoves,

    /// The squares each piece in hand may be dropped on, by role —
    /// crazyhouse only, and only for the side to move.
    @Default(IMapConst({})) IMap<PieceRole, ISet<String>> legalDrops,

    /// The pieces each side holds in hand: crazyhouse's captures, waiting to
    /// be dropped. Empty for every other variant.
    @Default(IMapConst({})) IMap<Piece, int> pockets,
    @Default(IMapConst({})) IMap<Piece, int> capturedPieces,
    @Default(false) bool inCheck,
    @Default(false) bool checkmate,
    @Default(false) bool stalemate,
    @Default(true) bool isSpectator,

    /// Watchers on this board right now, guests included. Null means the frame
    /// did not say — which is not the same as nobody being here.
    int? viewers,
    String? fen,

    /// Where this round's board started, as the snapshot named it. A board
    /// built from the variant alone starts where the variant says — for
    /// Chess960, a rank of its own — and could not replay the round without it.
    String? startFen,
    GameSide? ownSide,

    /// Which side the computer plays, as the live snapshot said (EG-883).
    @Default(false) bool whiteIsBot,
    @Default(false) bool blackIsBot,
  }) = _GameState;
}

extension GameStateBots on GameState {
  /// Whether the computer sits at [side]: the frame's own flag, or the seat's
  /// user being the computer — the per-game topic carries the seats and not
  /// the flags, the live snapshot the flags and not always the seats.
  bool isBotAt(GameSide side) => switch (side) {
    .white => whiteIsBot || (lobbyGame?.whitePlayer?.isBot ?? false),
    .black => blackIsBot || (lobbyGame?.blackPlayer?.isBot ?? false),
  };
}

extension GameStateTable on GameState {
  /// Whether this is a table the server closed before anybody joined it.
  ///
  /// The board's own status still reads "waiting for opponent": only the
  /// lobby record says the table is gone — closed because its creator was
  /// away for a minute (EG-780), or because it waited past the lobby's limit.
  bool get isClosedTable =>
      status == .waitingForOpponent && lobbyGame?.status == .canceled;
}
