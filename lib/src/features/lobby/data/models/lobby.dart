// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'lobby.freezed.dart';
part 'lobby.g.dart';

String? serializeGameModelStatus(GameModelStatus? value) => value?.name;

Map<String, dynamic> serializeCreateGameRequest(CreateGameRequest value) =>
    value.toJson();

Map<String, dynamic> serializeSetCommissionRequest(
  SetCommissionRequest value,
) => value.toJson();

LobbyResponse deserializeLobbyResponse(Map<String, dynamic> json) =>
    LobbyResponse.fromJson(json);

GameModel deserializeGameModel(Map<String, dynamic> json) =>
    GameModel.fromJson(json);

StompGameModel deserializeStompGameModel(Map<String, dynamic> json) =>
    StompGameModel.fromJson(json);

List<GameModel> deserializeGameModelList(List<Map<String, dynamic>> json) =>
    json.map((modelJson) => deserializeGameModel(modelJson)).toList();

@Freezed(copyWith: false, equal: false, fromJson: true, toJson: false)
abstract class LobbyResponse with _$LobbyResponse {
  const factory LobbyResponse({
    required String topicFilterName,
    required PageModel<GameModel> page,
  }) = _LobbyResponse;

  factory LobbyResponse.fromJson(Map<String, dynamic> json) =>
      _$LobbyResponseFromJson(json);
}

/// Body of `POST /lobby`.
///
/// [screenCapable] is the creator's declaration for a recorded game: true when
/// this browser can share a whole screen, so the server requires the screen
/// beside the camera and the microphone. It is set by the repository after
/// mapping, because the draft does not carry it, and an unrecorded game leaves
/// it null — which the body omits rather than sending as a null.
@Freezed(copyWith: true, equal: false, fromJson: false, toJson: true)
abstract class CreateGameRequest with _$CreateGameRequest {
  const factory CreateGameRequest({
    required double bet,
    required GameModelSideSelection side,
    required GameModelVariant variant,
    required GameModelType type,
    required GameModelTimeLimit timeLimit,
    @Default(0) int time,
    @Default(0) int timeIncrement,
    @Default(false) bool recordable,
    int? ratingRangeMin,
    int? ratingRangeMax,
    String? nicknameToChallenge,
    @JsonKey(includeIfNull: false) bool? screenCapable,
  }) = _CreateGameRequest;
}

/// Body of `PUT /lobby/commission`. Mirrors the backend `LobbyCommissionDto`,
/// which accepts exactly these two fields; [commission] is the amount ADDED to
/// the game's existing commission, not the new total.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class SetCommissionRequest with _$SetCommissionRequest {
  const factory SetCommissionRequest({
    required String id,
    required num commission,
  }) = _SetCommissionRequest;

  const SetCommissionRequest._();
}
