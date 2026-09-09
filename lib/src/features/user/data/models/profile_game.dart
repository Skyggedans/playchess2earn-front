// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'profile_game.freezed.dart';
part 'profile_game.g.dart';

/// Wire model for one finished game in a user's profile history — mirrors the
/// backend `GameHistoryDto`.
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
    required int playedAt,

    /// Whether the game counted for rating, as the server decided it.
    ///
    /// Defaulted so a client talking to a backend that predates the field reads
    /// "not rated" rather than throwing — the same shape the fair-play fields
    /// take.
    @Default(false) bool isRated,

    /// Whether it was played inside a tournament.
    @Default(false) bool isTournament,

    /// Set only when a Tribunal confirmed the opponent cheated in THIS game and
    /// the stake plus the platform's fee were paid back. Null for essentially
    /// every game ever played.
    double? fairPlayRefund,
    int? fairPlayCaseId,
    int? fairPlayRatingRestored,
  }) = _ProfileGameModel;

  factory ProfileGameModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileGameModelFromJson(json);
}
