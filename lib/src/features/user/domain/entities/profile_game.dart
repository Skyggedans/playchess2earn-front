import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

part 'profile_game.freezed.dart';

/// One finished game in a user's profile history, expressed relative to that
/// user (their side, opponent and winnings). Mirrors the backend
/// `GameHistoryDto`, with the variant decoded to the shared [GameVariant] at
/// the data boundary. [winnerSide] is the side that won, or null for a draw.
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
    required DateTime playedAt,

    /// Whether the game counted for rating — the server's own answer, not
    /// `stake > 0`. A tournament game carries no stake and is rated all the
    /// same, which is exactly the case the client used to get wrong.
    @Default(false) bool isRated,

    /// Whether it was played inside a tournament.
    @Default(false) bool isTournament,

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
  }) = _ProfileGame;
}
