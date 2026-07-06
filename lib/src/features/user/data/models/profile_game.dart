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
  }) = _ProfileGameModel;

  factory ProfileGameModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileGameModelFromJson(json);
}
