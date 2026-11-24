import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/enums/profile_game_conclusion_reason.dart';

part 'profile_game.freezed.dart';

/// One finished round in a user's profile history, expressed relative to that
/// user (their side, opponent and winnings). Mirrors the backend
/// `GameHistoryDto`, with the variant decoded to the shared [GameVariant] at
/// the data boundary. [winnerSide] is the side that won, or null for a draw.
///
/// A staked series is several of these under one [id] — the game's — one per
/// round, told apart by [roundNumber] (EG-490). Everything else on the row,
/// [playedAt] and the money included, is the round's own.
@Freezed(fromJson: false, toJson: false)
abstract class ProfileGame with _$ProfileGame {
  const factory ProfileGame({
    required String id,
    required GameVariant variant,
    required GameSpeedClass speed,
    required int timeBase,
    required int timeIncrement,
    required String? opponentNickname,
    required int? opponentRating,
    required GameSide side,
    required GameSide? winnerSide,
    required int ratingDelta,
    required double stake,
    required double money,

    /// When the round ended.
    required DateTime playedAt,

    /// Which round of the match this is, 1-based, out of the [roundCount] the
    /// match has had so far. A single game is round 1 of 1.
    @Default(1) int roundNumber,
    @Default(1) int roundCount,

    /// A fair-play verdict annulled this round. [winnerSide] still says who
    /// won it on the board; the round counts as nobody's win and nobody's
    /// loss.
    @Default(false) bool isAnnulled,

    /// Whether the game counted for rating — the server's own answer, not
    /// `stake > 0`. A tournament game carries no stake and is rated all the
    /// same, which is exactly the case the client used to get wrong.
    @Default(false) bool isRated,

    /// Whether it was played inside a tournament.
    @Default(false) bool isTournament,

    /// The tournament's name, for the row that draws it under a trophy. Null
    /// for an ordinary game, and for a tournament whose row has since gone.
    String? tournamentName,

    /// Whether the player whose history this is marked the game (EG-655).
    @Default(false) bool isBookmarked,

    /// What a Tribunal put back after confirming the opponent cheated in this
    /// game: the stake plus the service fee the platform took on it.
    ///
    /// Nullable rather than zero, because absent and "nothing was returned" are
    /// different claims and only the first is true of an ordinary game.
    double? fairPlayRefund,
    int? fairPlayCaseId,

    /// Rating points credited back, when there were any.
    ///
    /// "Credited back", never "corrected" — rd, volatility, games played and
    /// every game since are untouched. The copy has to say the same.
    int? fairPlayRatingRestored,

    /// When the refund was paid.
    DateTime? fairPlayRefundPaidAt,

    /// The opponent's playing title (GM, IM, FM…), or null.
    String? opponentTitle,

    /// The round's last position, as FEN — the board a row previews (EG-814).
    /// Null for a round with nothing on record, which then has no preview.
    String? finalFen,

    /// The move into [finalFen], as UCI (`e2e4`, `P@e4`), for its highlight.
    String? lastMove,

    /// Full moves played; 0 when none were recorded.
    @Default(0) int moveCount,

    /// The rule that ended the round, or null when the server kept none.
    ProfileGameConclusionReason? conclusionReason,
  }) = _ProfileGame;
}
