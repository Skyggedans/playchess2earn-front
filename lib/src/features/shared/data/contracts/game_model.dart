// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'game_model.freezed.dart';
part 'game_model.g.dart';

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

enum GameModelSide { WHITE, BLACK }

enum GameModelSideSelection { RANDOM, WHITE, BLACK }

enum GameModelStatus { WAIT, ACCEPTED, CANCELED }

enum GameModelType { PUBLIC, CHALLENGE, TOURNAMENT }

enum GameModelTimeLimit { LIMITED, UNLIMITED }

enum GameModelRating { CASUAL, RATED }

enum GameModelSpeed { BULLET, BLITZ, RAPID, CLASSICAL, CORRESPONDENCE }

GameModel deserializeGameModel(Map<String, dynamic> json) =>
    GameModel.fromJson(json);

@Freezed(copyWith: false, equal: false)
abstract class GameModel with _$GameModel {
  const factory GameModel({
    required String id,
    required double bet,
    required GameModelSideSelection side,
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
    bool? creatorOnline,
    String? nicknameToChallenge,
    GameModelStatus? status,
    int? position,
  }) = _GameModel;

  factory GameModel.fromJson(Map<String, dynamic> json) =>
      _$GameModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class StompGameModel with _$StompGameModel {
  const factory StompGameModel({
    required String id,
    @JsonKey(name: 'b') required double bet,
    @JsonKey(name: 's') required GameModelSideSelection side,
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
    @JsonKey(name: 'an') String? acceptedNickname,
    @JsonKey(name: 'wp') StompUserModel? whitePlayer,
    @JsonKey(name: 'bp') StompUserModel? blackPlayer,
    @JsonKey(name: 'wo') bool? whitePlayerOnline,
    @JsonKey(name: 'bo') bool? blackPlayerOnline,
    @JsonKey(name: 'co') bool? creatorOnline,
    @JsonKey(name: 'nc') String? nicknameToChallenge,
    @JsonKey(name: 'st') GameModelStatus? status,
    @JsonKey(name: 'p') int? position,
  }) = _StompGameModel;

  factory StompGameModel.fromJson(Map<String, dynamic> json) =>
      _$StompGameModelFromJson(json);
}
