// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';

part 'lobby.freezed.dart';
part 'lobby.g.dart';

String? serializeGameModelStatus(GameModelStatus? value) =>
    _$GameModelStatusEnumMap[value];

Map<String, dynamic> serializeCreateGameRequest(CreateGameRequest value) =>
    value.toJson();

Map<String, dynamic> serializeSetCommissionRequest(
        SetCommissionRequest value) =>
    value.toJson();

LobbyResponse deserializeLobbyResponse(Map<String, dynamic> json) =>
    LobbyResponse.fromJson(json);

GameModel deserializeGameModel(Map<String, dynamic> json) =>
    GameModel.fromJson(json);

List<GameModel> deserializeGameModelList(List<Map<String, dynamic>> json) =>
    json.map((modelJson) => deserializeGameModel(modelJson)).toList();

enum GameModelMode {
  CLASSIC,
}

enum GameModelColor {
  RANDOM,
  WHITE,
  BLACK,
}

enum GameModelStatus {
  WAIT,
  ACCEPTED,
  CANCELED,
}

enum GameModelType {
  PUBLIC,
  CHALLENGE,
}

enum GameModelTime {
  LIMITED,
  UNLIMITED,
}

enum GameModelRating {
  CASUAL,
  RATED,
}

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: true,
  toJson: false,
)
class LobbyResponse with _$LobbyResponse {
  const factory LobbyResponse({
    required String topicFilterName,
    required PageModel<GameModel> page,
  }) = _LobbyResponse;

  const LobbyResponse._();

  factory LobbyResponse.fromJson(Map<String, dynamic> json) =>
      _$LobbyResponseFromJson(json);

  Lobby toEntity() => LobbyMapper().convert(this);
}

@Freezed(
  copyWith: false,
  equal: false,
)
class GameModel with _$GameModel {
  const factory GameModel({
    required String id,
    required double bet,
    required GameModelColor color,
    required GameModelMode mode,
    required GameModelTime gameTime,
    required GameModelType type,
    @Default(GameModelRating.CASUAL) GameModelRating rating,
    required String createdAt,
    @Default(0) int time,
    @Default(0) int timeIncrement,
    @Default(false) bool recordMode,
    @Default(0) double? commission,
    double? ratingRangeMin,
    double? ratingRangeMax,
    String? creatorNickname,
    UserModel? creatorUser,
    String? confirmedNickname,
    UserModel? whitePlayer,
    UserModel? blackPlayer,
    bool? whitePlayerOnline,
    bool? blackPlayerOnline,
    String? nicknameToChallenge,
    GameModelStatus? status,
    int? position,
  }) = _GameModel;

  const GameModel._();

  factory GameModel.fromEntity(Game entity) => LobbyMapper().convert(entity);

  factory GameModel.fromJson(Map<String, dynamic> json) =>
      _$GameModelFromJson(json);

  Game toEntity() => LobbyMapper().convert(this);
}

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
  toJson: true,
)
class CreateGameRequest with _$CreateGameRequest {
  const factory CreateGameRequest({
    required double bet,
    required GameModelColor color,
    required GameModelMode mode,
    required GameModelType type,
    required GameModelTime gameTime,
    @Default(0) int time,
    @Default(0) int timeIncrement,
    @Default(false) bool recordMode,
    int? ratingRangeMin,
    int? ratingRangeMax,
    String? nicknameToChallenge,
  }) = _CreateGameRequest;

  const CreateGameRequest._();

  factory CreateGameRequest.fromEntity(Game entity) =>
      LobbyMapper().convert(entity);
}

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
  toJson: true,
)
class SetCommissionRequest with _$SetCommissionRequest {
  const factory SetCommissionRequest({
    required String id,
    required num commission,
    String? nicknameToChallenge,
  }) = _SetCommissionRequest;

  const SetCommissionRequest._();
}

@AutoMappr(
  [
    MapType<GameModel, Game>(
      fields: [
        Field('creator', from: 'creatorUser'),
        Field('opponentRatingRangeMin', from: 'ratingRangeMin'),
        Field('opponentRatingRangeMax', from: 'ratingRangeMax'),
        Field('recordable', from: 'recordMode'),
        Field('side', from: 'color'),
        Field('timeLimit', from: 'gameTime'),
        Field('variant', from: 'mode'),
      ],
    ),
    MapType<Game, CreateGameRequest>(
      fields: [
        Field('creatorUser', from: 'creator'),
        Field('color', from: 'side'),
        Field('gameTime', from: 'timeLimit'),
        Field('mode', from: 'variant'),
        Field('ratingRangeMin', from: 'opponentRatingRangeMin'),
        Field('ratingRangeMax', from: 'opponentRatingRangeMax'),
        Field('recordMode', from: 'recordable'),
        Field('createdAt', ignore: true),
      ],
    ),
    MapType<LobbyResponse, Lobby>(
      fields: [
        Field('filteredTopic', from: 'topicFilterName'),
      ],
    ),
  ],
  converters: converters,
)
class LobbyMapper extends $LobbyMapper {}
