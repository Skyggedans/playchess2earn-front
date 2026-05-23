// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/data/mappers/lobby_mapper.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

export 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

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

  const LobbyResponse._();

  factory LobbyResponse.fromJson(Map<String, dynamic> json) =>
      _$LobbyResponseFromJson(json);

  Lobby toEntity() => LobbyMapper().convert(this);
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class CreateGameRequest with _$CreateGameRequest {
  const factory CreateGameRequest({
    required double bet,
    required GameModelSide side,
    required GameModelVariant variant,
    required GameModelType type,
    required GameModelTimeLimit timeLimit,
    @Default(0) int time,
    @Default(0) int timeIncrement,
    @Default(false) bool recordable,
    int? ratingRangeMin,
    int? ratingRangeMax,
    String? nicknameToChallenge,
  }) = _CreateGameRequest;

  const CreateGameRequest._();

  factory CreateGameRequest.fromEntity(Game entity) =>
      LobbyMapper().convert(entity);
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class SetCommissionRequest with _$SetCommissionRequest {
  const factory SetCommissionRequest({
    required String id,
    required num commission,
    String? nicknameToChallenge,
  }) = _SetCommissionRequest;

  const SetCommissionRequest._();
}
