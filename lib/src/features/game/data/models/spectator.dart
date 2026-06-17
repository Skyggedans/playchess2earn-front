// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';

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
  }) = _SpectatorModel;

  factory SpectatorModel.fromJson(Map<String, dynamic> json) =>
      _$SpectatorModelFromJson(json);
}

extension SpectatorModelX on SpectatorModel {
  Spectator toEntity() => Spectator(
    userId: userId,
    nickname: nickname,
    rating: rating,
    avatarUrl: avatarUrl,
  );
}
