// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';

part 'lobby.freezed.dart';
part 'lobby.g.dart';

String? serializeLobbyStatus(LobbyStatus? value) => _$LobbyStatusEnumMap[value];

Map<String, dynamic> serializeCreateGameRequest(CreateGameRequest value) =>
    value.toJson();

Map<String, dynamic> serializeSetCommissionRequest(
        SetCommissionRequest value) =>
    value.toJson();

GameModel deserializeGameModel(Map<String, dynamic> json) =>
    GameModel.fromJson(json);

List<GameModel> deserializeGameModelList(List<Map<String, dynamic>> json) =>
    json.map((modelJson) => deserializeGameModel(modelJson)).toList();

enum LobbyGameMode {
  CLASSIC,
}

enum LobbyColor {
  RANDOM,
  WHITE,
  BLACK,
}

enum LobbyStatus {
  WAIT,
  ACCEPTED,
  CANCELED,
}

enum LobbyType {
  PUBLIC,
  CHALLENGE,
}

enum LobbyGameTime {
  LIMITED,
  UNLIMITED,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class GameModel with _$GameModel {
  const factory GameModel({
    required String id,
    required double bet,
    required LobbyColor color,
    required LobbyGameMode mode,
    required LobbyGameTime gameTime,
    required LobbyType type,
    @Default(0) int time,
    @Default(0) int? timeIncrement,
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
    LobbyStatus? status,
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
    required LobbyColor color,
    required LobbyGameMode mode,
    required LobbyType type,
    required LobbyGameTime gameTime,
    @Default(0) int time,
    @Default(0) int? timeIncrement,
    @Default(false) bool recordMode,
    double? ratingRangeMin,
    double? ratingRangeMax,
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
        Field('kind', from: 'type'),
        Field('recordable', from: 'recordMode'),
        Field('side', from: 'color'),
        Field('timeLimit', from: 'gameTime'),
        Field('type', from: 'mode'),
      ],
    ),
    MapType<Game, GameModel>(
      fields: [
        Field('creatorUser', from: 'creator'),
        Field('color', from: 'side'),
        Field('gameTime', from: 'timeLimit'),
        Field('mode', from: 'type'),
        Field('recordMode', from: 'recordable'),
        Field('type', from: 'kind'),
      ],
    ),
    MapType<Game, CreateGameRequest>(
      fields: [
        Field('creatorUser', from: 'creator'),
        Field('color', from: 'side'),
        Field('gameTime', from: 'timeLimit'),
        Field('mode', from: 'type'),
        Field('recordMode', from: 'recordable'),
        Field('type', from: 'kind'),
      ],
    ),
  ],
  converters: converters,
)
class LobbyMapper extends $LobbyMapper {}
