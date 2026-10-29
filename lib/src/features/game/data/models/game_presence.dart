// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_presence.freezed.dart';
part 'game_presence.g.dart';

GamePresenceModel deserializeGamePresenceModel(Map<String, dynamic> json) =>
    GamePresenceModel.fromJson(json);

/// Who is currently connected to a live game — mirrors the backend
/// `StompGamePresenceDto` (compact keys), broadcast on
/// `/topic/game/{gameId}/presence` whenever a player drops or returns.
@Freezed(copyWith: false, equal: false)
abstract class GamePresenceModel with _$GamePresenceModel {
  const factory GamePresenceModel({
    @JsonKey(name: 'id') required String gameId,
    @JsonKey(name: 'wo') @Default(true) bool isWhiteOnline,
    @JsonKey(name: 'bo') @Default(true) bool isBlackOnline,

    /// Epoch ms at which the first offline player forfeits.
    @JsonKey(name: 'fd') int? forfeitDeadline,

    /// Epoch ms at which white forfeits for a lapsed capture in a Full game
    /// (GR-PRES-17); absent while none runs.
    @JsonKey(name: 'wcd') int? whiteCaptureDeadline,

    /// Epoch ms at which black forfeits for a lapsed capture in a Full game
    /// (GR-PRES-17); absent while none runs.
    @JsonKey(name: 'bcd') int? blackCaptureDeadline,
  }) = _GamePresenceModel;

  factory GamePresenceModel.fromJson(Map<String, dynamic> json) =>
      _$GamePresenceModelFromJson(json);
}
