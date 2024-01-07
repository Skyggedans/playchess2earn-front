// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/lobby.auto_mappr.dart';
import 'package:playchess2earn/src/types/types.dart';

part 'lobby.freezed.dart';
part 'lobby.g.dart';

String? serializeLobbyStatus(LobbyStatus value) => _$LobbyStatusEnumMap[value];

Map<String, dynamic> serializeCreateGameRequest(CreateGameRequest value) =>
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

enum LobbyRecordMode {
  ALL,
  NONE,
  SCREEN,
  CAMERA,
  VOICE,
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

@Freezed(
  copyWith: false,
  equal: false,
)
class GameModel with _$GameModel {
  const factory GameModel({
    required String id,
    required num bet,
    required int time,
    @Default(0) int timePerMove,
    required num ratingRangeMin,
    required num ratingRangeMax,
    required LobbyGameMode mode,
    required LobbyRecordMode recordMode,
    required LobbyColor color,
    required LobbyStatus status,
    required String creatorNickname,
    required num commission,
    required LobbyType type,
    String? whitePlayer,
    String? blackPlayer,
    bool? whitePlayerOnline,
    bool? blackPlayerOnline,
    String? nicknameToChallenge,
  }) = _GameModel;

  const GameModel._();

  factory GameModel.fromJson(Map<String, dynamic> json) =>
      _$GameModelFromJson(json);

  Game toEntity() => GameMapper().convert(this);
}

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
  toJson: true,
)
class CreateGameRequest with _$CreateGameRequest {
  const factory CreateGameRequest({
    required num bet,
    required int time,
    // required int timePerMove,
    required num ratingRangeMin,
    required num ratingRangeMax,
    required LobbyColor color,
    required LobbyGameMode mode,
    required LobbyRecordMode recordMode,
    required LobbyType type,
    String? nicknameToChallenge,
  }) = _CreateGameRequest;

  const CreateGameRequest._();

  factory CreateGameRequest.fromEntity(Game entity) =>
      GameMapper().convert(entity);
}

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
)
class SetCommissionRequest with _$SetCommissionRequest {
  const factory SetCommissionRequest({
    required String id,
    required num commission,
    String? nicknameToChallenge,
  }) = _SetCommissionRequest;

  const SetCommissionRequest._();
}

@AutoMappr([
  MapType<GameModel, Game>(
    fields: [
      Field('bet', custom: GameMapper.mapBetToMoney),
      Field('commission', custom: GameMapper.mapCommissionToMoney),
      Field('kind', custom: GameMapper.mapTypeToGameKind),
      Field('recordingMode', custom: GameMapper.mapRecordModeToRecordingMode),
      Field('side', custom: GameMapper.mapColorToGameSide),
      Field('status', custom: GameMapper.mapStatusToGameStatus),
      Field('time', custom: GameMapper.mapTimeToDuration),
      Field('type', custom: GameMapper.mapModeToGameType),
      Field('ratingRangeMin', custom: GameMapper.mapRatingRangeMinTruncate),
      Field('ratingRangeMax', custom: GameMapper.mapRatingRangeMaxTruncate),
    ],
  ),
  MapType<Game, GameModel>(
    fields: [
      Field('bet', custom: GameMapper.mapBetToNum),
      Field('color', custom: GameMapper.mapGameSideToColor),
      Field('commission', custom: GameMapper.mapCommissionToNum),
      Field('mode', custom: GameMapper.mapGameTypeToMode),
      Field('ratingRangeMin', custom: GameMapper.mapRatingRangeMinToNum),
      Field('ratingRangeMax', custom: GameMapper.mapRatingRangeMaxToNum),
      Field('recordMode', custom: GameMapper.mapRecordingModeToRecordMode),
      Field('status', custom: GameMapper.mapGameStatusToStatus),
      Field('time', custom: GameMapper.mapTimeToInt),
      Field('type', custom: GameMapper.mapGameKindToType),
    ],
  ),
  MapType<Game, CreateGameRequest>(
    fields: [
      Field('bet', custom: GameMapper.mapBetToNum),
      Field('color', custom: GameMapper.mapGameSideToColor),
      Field('mode', custom: GameMapper.mapGameTypeToMode),
      Field('ratingRangeMin', custom: GameMapper.mapRatingRangeMinToNum),
      Field('ratingRangeMax', custom: GameMapper.mapRatingRangeMaxToNum),
      Field('recordMode', custom: GameMapper.mapRecordingModeToRecordMode),
      Field('time', custom: GameMapper.mapTimeToInt),
      Field('type', custom: GameMapper.mapGameKindToType),
    ],
  ),
])
class GameMapper extends $GameMapper {
  static Money mapBetToMoney(GameModel model) =>
      Money.parse(model.bet.toString(), code: 'USDT');

  static num mapBetToNum(Game entity) =>
      entity.bet.amount.toDecimal().toDouble();

  static Money mapCommissionToMoney(GameModel model) =>
      Money.parse(model.commission.toString(), code: 'USDT');

  static num mapCommissionToNum(Game entity) =>
      entity.commission?.amount.toDecimal().toDouble() ?? 0;

  static GameSide mapColorToGameSide(GameModel model) => switch (model.color) {
        LobbyColor.BLACK => GameSide.black,
        LobbyColor.WHITE => GameSide.white,
        LobbyColor.RANDOM => GameSide.random,
      };

  static LobbyColor mapGameSideToColor(Game entity) => switch (entity.side) {
        GameSide.black => LobbyColor.BLACK,
        GameSide.white => LobbyColor.WHITE,
        GameSide.random => LobbyColor.RANDOM,
      };

  static GameKind mapTypeToGameKind(GameModel model) => switch (model.type) {
        LobbyType.CHALLENGE => GameKind.challenge,
        LobbyType.PUBLIC => GameKind.public,
      };

  static LobbyType mapGameKindToType(Game entity) => switch (entity.kind) {
        GameKind.challenge => LobbyType.CHALLENGE,
        GameKind.public => LobbyType.PUBLIC,
      };

  static GameType mapModeToGameType(GameModel model) => switch (model.mode) {
        LobbyGameMode.CLASSIC => GameType.classic,
      };

  static LobbyGameMode mapGameTypeToMode(Game entity) => switch (entity.type) {
        GameType.classic => LobbyGameMode.CLASSIC,
        GameType.crazyHouse => LobbyGameMode.CLASSIC,
        GameType.chess360 => LobbyGameMode.CLASSIC,
        GameType.kingOfTheHill => LobbyGameMode.CLASSIC,
        GameType.threeCheck => LobbyGameMode.CLASSIC,
        GameType.antiChess => LobbyGameMode.CLASSIC,
        GameType.atomic => LobbyGameMode.CLASSIC,
        GameType.horde => LobbyGameMode.CLASSIC,
        _ => LobbyGameMode.CLASSIC,
      };

  static GameStatus mapStatusToGameStatus(GameModel model) =>
      switch (model.status) {
        LobbyStatus.WAIT => GameStatus.waiting,
        LobbyStatus.ACCEPTED => GameStatus.accepted,
        LobbyStatus.CANCELED => GameStatus.canceled,
      };

  static LobbyStatus mapGameStatusToStatus(Game entity) =>
      switch (entity.status) {
        GameStatus.waiting => LobbyStatus.WAIT,
        GameStatus.accepted => LobbyStatus.ACCEPTED,
        GameStatus.canceled => LobbyStatus.CANCELED,
      };

  static GameRecordingMode mapRecordModeToRecordingMode(GameModel model) =>
      switch (model.recordMode) {
        LobbyRecordMode.NONE => GameRecordingMode.none,
        LobbyRecordMode.ALL => GameRecordingMode.all,
        LobbyRecordMode.VOICE => GameRecordingMode.voice,
        LobbyRecordMode.SCREEN => GameRecordingMode.screen,
        LobbyRecordMode.CAMERA => GameRecordingMode.camera,
      };

  static LobbyRecordMode mapRecordingModeToRecordMode(Game entity) =>
      switch (entity.recordingMode) {
        GameRecordingMode.none => LobbyRecordMode.NONE,
        GameRecordingMode.all => LobbyRecordMode.ALL,
        GameRecordingMode.voice => LobbyRecordMode.VOICE,
        GameRecordingMode.screen => LobbyRecordMode.SCREEN,
        GameRecordingMode.camera => LobbyRecordMode.CAMERA,
      };

  static int mapRatingRangeMinTruncate(GameModel model) =>
      model.ratingRangeMin.truncate();

  static int mapRatingRangeMaxTruncate(GameModel model) =>
      model.ratingRangeMax.truncate();

  static num mapRatingRangeMinToNum(Game entity) =>
      entity.ratingRangeMin?.toDouble() ?? 0;

  static num mapRatingRangeMaxToNum(Game entity) =>
      entity.ratingRangeMax?.toDouble() ?? 0;

  static int mapTimeToInt(Game entity) => entity.time.inSeconds;

  static Duration mapTimeToDuration(GameModel model) =>
      Duration(seconds: model.time);
}
