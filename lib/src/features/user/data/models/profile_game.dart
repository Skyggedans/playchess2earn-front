// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'profile_game.freezed.dart';
part 'profile_game.g.dart';

/// Wire model for one finished round in a user's profile history — mirrors the
/// backend `GameHistoryDto`.
///
/// One row per ROUND, not per game (EG-490): a staked series plays every
/// rematch as a new round of the same game, so [id] — the GAME's — repeats
/// across the rows of a series, and [roundNumber] tells them apart.
@Freezed(copyWith: false, equal: false)
abstract class ProfileGameModel with _$ProfileGameModel {
  const factory ProfileGameModel({
    required String id,
    required GameModelVariant variant,
    required GameModelSpeed speed,
    required int timeBase,
    required int timeIncrement,
    String? opponentNickname,
    int? opponentRating,
    required GameModelSide side,
    GameModelSide? winnerSide,
    required int ratingDelta,
    required double stake,
    required double money,

    /// When the round ended, epoch milliseconds.
    required int playedAt,

    /// Which round of the match this row is, 1-based, and how many the match
    /// has had so far.
    ///
    /// Defaulted to one of one so a backend from before rounds reads as the
    /// single-round game every row then was.
    @Default(1) int roundNumber,
    @Default(1) int roundCount,

    /// A fair-play verdict annulled this round: [winnerSide] still says who
    /// won it on the board, but it counts as nobody's win and nobody's loss.
    @JsonKey(name: 'annulled') @Default(false) bool isAnnulled,

    /// Whether the game counted for rating, as the server decided it.
    ///
    /// Defaulted so a client talking to a backend that predates the field reads
    /// "not rated" rather than throwing — the same shape the fair-play fields
    /// take.
    @Default(false) bool isRated,

    /// Whether it was played inside a tournament.
    @Default(false) bool isTournament,

    /// The tournament's name. Absent from a server that predates it, which
    /// reads as "no name to draw" rather than throwing.
    String? tournamentName,

    /// Whether the reader marked this game. Defaulted for the same reason.
    @Default(false) bool isBookmarked,

    /// Set only when a Tribunal confirmed the opponent cheated in THIS game and
    /// the stake plus the platform's fee were paid back. Null for essentially
    /// every game ever played.
    double? fairPlayRefund,
    int? fairPlayCaseId,
    int? fairPlayRatingRestored,

    /// When the refund was paid, epoch milliseconds.
    int? fairPlayRefundPaidAt,
  }) = _ProfileGameModel;

  factory ProfileGameModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileGameModelFromJson(json);
}
