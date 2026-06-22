// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_round_model.freezed.dart';
part 'game_round_model.g.dart';

/// One round of a game (rematch series), as returned by `GET /game/{id}/rounds`.
/// Only the fields the round-history dropdown + analysis board need are mapped;
/// the heavy `moves`/`evaluation` payload is ignored.
@Freezed(copyWith: false, equal: false)
abstract class GameRoundModel with _$GameRoundModel {
  const factory GameRoundModel({
    required int number,
    String? status,
    String? winnerSide,
    String? fen,
  }) = _GameRoundModel;

  // status / winnerSide are the backend GameStatus / GameSide enum names.

  factory GameRoundModel.fromJson(Map<String, dynamic> json) =>
      _$GameRoundModelFromJson(json);
}
