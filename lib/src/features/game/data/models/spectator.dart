// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'spectator.freezed.dart';
part 'spectator.g.dart';

SpectatorModel deserializeSpectatorModel(Map<String, dynamic> json) =>
    SpectatorModel.fromJson(json);

/// Inbound spectator row — mirrors the backend `StompSpectatorDto` (compact
/// keys), broadcast on `/topic/game/{gameId}/spectators` and returned by the
/// REST snapshot.
@Freezed(copyWith: false, equal: false)
abstract class SpectatorModel with _$SpectatorModel {
  const factory SpectatorModel({
    @JsonKey(name: 'id') required int userId,
    @JsonKey(name: 'n') required String nickname,
    @JsonKey(name: 'ra') required int rating,
    @JsonKey(name: 'a') String? avatarUrl,
    @JsonKey(name: 't') String? title,
  }) = _SpectatorModel;

  factory SpectatorModel.fromJson(Map<String, dynamic> json) =>
      _$SpectatorModelFromJson(json);
}

/// The audience frame — mirrors the backend `StompGameAudienceDto`.
///
/// [viewers] is absent on a server older than the audience frame, which sent a
/// bare list; [GameAudienceModel.fromAny] handles both so the two halves can be
/// deployed in either order.
@Freezed(copyWith: false, equal: false)
abstract class GameAudienceModel with _$GameAudienceModel {
  const factory GameAudienceModel({
    @JsonKey(name: 'vw') @Default(0) int viewers,
    @JsonKey(name: 'sp')
    @Default(<SpectatorModel>[])
    List<SpectatorModel> spectators,
  }) = _GameAudienceModel;

  factory GameAudienceModel.fromJson(Map<String, dynamic> json) =>
      _$GameAudienceModelFromJson(json);

  /// Reads either the audience frame or the bare list that preceded it.
  ///
  /// An older server counted nobody it could not name, so the list's own length
  /// is the closest honest answer available from it.
  factory GameAudienceModel.fromAny(dynamic data) {
    if (data is List) {
      final spectators = List<Map<String, dynamic>>.from(
        data,
      ).map(SpectatorModel.fromJson).toList();

      return GameAudienceModel(
        viewers: spectators.length,
        spectators: spectators,
      );
    }

    return GameAudienceModel.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
