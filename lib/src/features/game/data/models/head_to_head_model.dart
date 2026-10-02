// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'head_to_head_model.freezed.dart';
part 'head_to_head_model.g.dart';

/// The head-to-head record between the two players at a board, as returned by
/// `GET /game/{gameId}/h2h`.
///
/// A REST read, so the keys are spelled out — only the STOMP frames use the
/// one- and two-letter form.
@Freezed(copyWith: false, equal: false)
abstract class HeadToHeadModel with _$HeadToHeadModel {
  const factory HeadToHeadModel({
    String? whiteNickname,
    String? blackNickname,
    @Default(0.0) double whiteScore,
    @Default(0.0) double blackScore,

    /// This match's own total — absent from a server that predates it.
    int? matchWhiteScore,
    int? matchBlackScore,
    @Default(0) int boards,
    @Default(<HeadToHeadRoundModel>[]) List<HeadToHeadRoundModel> rounds,
  }) = _HeadToHeadModel;

  factory HeadToHeadModel.fromJson(Map<String, dynamic> json) =>
      _$HeadToHeadModelFromJson(json);
}

/// One past board, already expressed from the watched game's seats — the server
/// flips a row that was played with the colours the other way round.
@Freezed(copyWith: false, equal: false)
abstract class HeadToHeadRoundModel with _$HeadToHeadRoundModel {
  const factory HeadToHeadRoundModel({
    required String gameId,
    required int roundNumber,
    int? playedAt,
    @Default(0.5) double whiteScore,
    int? whiteRatingAfter,
    int? whiteRatingDelta,
    int? blackRatingAfter,
    int? blackRatingDelta,
    @Default(false) bool annulled,
  }) = _HeadToHeadRoundModel;

  factory HeadToHeadRoundModel.fromJson(Map<String, dynamic> json) =>
      _$HeadToHeadRoundModelFromJson(json);
}
