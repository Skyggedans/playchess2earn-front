// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/lobby.auto_mappr.dart';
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

StompGameModel deserializeStompGameModel(Map<String, dynamic> json) =>
    StompGameModel.fromJson(json);

List<GameModel> deserializeGameModelList(List<Map<String, dynamic>> json) =>
    json.map((modelJson) => deserializeGameModel(modelJson)).toList();

enum GameModelVariant {
  CLASSIC,
  CRAZY_HOUSE,
  CHESS_960,
  KING_OF_HILL,
  THREE_CHECK,
  ANTICHESS,
  ATOMIC,
  HORDE,
  RACING_KINGS,
}

enum GameModelSide {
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

enum GameModelTimeLimit {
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
    required GameModelSide side,
    required GameModelVariant variant,
    required GameModelTimeLimit timeLimit,
    required GameModelType type,
    @Default(GameModelRating.CASUAL) GameModelRating rating,
    required String createdAt,
    @Default(0) int time,
    @Default(0) int timeIncrement,
    @Default(false) bool recordable,
    @Default(0) double? commission,
    UserModel? creator,
    double? ratingRangeMin,
    double? ratingRangeMax,
    String? creatorNickname,
    String? acceptedNickname,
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
)
class StompGameModel with _$StompGameModel {
  const factory StompGameModel({
    required String id,
    @JsonKey(name: 'b') required double bet,
    @JsonKey(name: 's') required GameModelSide side,
    @JsonKey(name: 'v') required GameModelVariant variant,
    @JsonKey(name: 'tl') required GameModelTimeLimit timeLimit,
    @JsonKey(name: 'ty') required GameModelType type,
    @JsonKey(name: 'ra')
    @Default(GameModelRating.CASUAL)
    GameModelRating rating,
    @JsonKey(name: 'ca') required String createdAt,
    @JsonKey(name: 't') @Default(0) int time,
    @JsonKey(name: 'ti') @Default(0) int timeIncrement,
    @JsonKey(name: 'r') @Default(false) bool recordable,
    @JsonKey(name: 'c') @Default(0) double? commission,
    @JsonKey(name: 'cr') StompUserModel? creator,
    @JsonKey(name: 'mi') double? ratingRangeMin,
    @JsonKey(name: 'ma') double? ratingRangeMax,
    @JsonKey(name: 'cn') String? creatorNickname,
    @JsonKey(name: 'ac') String? acceptedNickname,
    @JsonKey(name: 'wp') StompUserModel? whitePlayer,
    @JsonKey(name: 'bp') StompUserModel? blackPlayer,
    @JsonKey(name: 'wo') bool? whitePlayerOnline,
    @JsonKey(name: 'bo') bool? blackPlayerOnline,
    @JsonKey(name: 'nc') String? nicknameToChallenge,
    @JsonKey(name: 'st') GameModelStatus? status,
    int? position,
  }) = _StompGameModel;

  const StompGameModel._();

  factory StompGameModel.fromEntity(Game entity) =>
      LobbyMapper().convert(entity);

  factory StompGameModel.fromJson(Map<String, dynamic> json) =>
      _$StompGameModelFromJson(json);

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
        Field('opponentRatingRangeMin', from: 'ratingRangeMin'),
        Field('opponentRatingRangeMax', from: 'ratingRangeMax'),
      ],
    ),
    MapType<StompGameModel, Game>(
      fields: [
        Field('opponentRatingRangeMin', from: 'ratingRangeMin'),
        Field('opponentRatingRangeMax', from: 'ratingRangeMax'),
      ],
    ),
    MapType<Game, CreateGameRequest>(
      fields: [
        Field('ratingRangeMin', from: 'opponentRatingRangeMin'),
        Field('ratingRangeMax', from: 'opponentRatingRangeMax'),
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
