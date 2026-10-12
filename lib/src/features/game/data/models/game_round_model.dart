// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'game_round_model.freezed.dart';
part 'game_round_model.g.dart';

/// One round of a game (rematch series), as returned by `GET /game/{id}/rounds`.
/// Only the fields the round-history dropdown + analysis board need are mapped;
/// the heavy `moves`/`evaluation` payload is ignored.
@Freezed(copyWith: false, equal: false)
abstract class GameRoundModel with _$GameRoundModel {
  const factory GameRoundModel({
    required int number,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    GameStateModelStatus? status,
    GameModelSide? winnerSide,
    String? fen,

    /// Null for a reason this build does not know, as on the frame: thrown,
    /// it lost the whole round list of the game.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    GameStateModelConclusionReason? conclusionReason,
    String? concludedBy,

    /// The round's own seats — every rematch swaps the colours (EG-501).
    String? whitePlayerNickname,
    String? blackPlayerNickname,
    @Default(false) bool annulled,
  }) = _GameRoundModel;

  factory GameRoundModel.fromJson(Map<String, dynamic> json) =>
      _$GameRoundModelFromJson(json);
}
