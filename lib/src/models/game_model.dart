// ignore_for_file: constant_identifier_names

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';

part 'game_model.freezed.dart';
part 'game_model.g.dart';

GameModel deserializeGameModel(Map<String, dynamic> json) =>
    GameModel.fromJson(json);

enum GameType {
  CLASSIC,
}

enum GameTime {
  ONE_MINUTE,
  TWO_MINUTE,
  THREE_MINUTE,
  FIVE_MINUTE,
  TEN_MINUTE,
  FIFTEEN_MINUTE,
  THIRTY_MINUTE,
}

enum GameSide {
  RANDOM,
  WHITE,
  BLACK,
}

enum GameRecordMode {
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

@Freezed(
  copyWith: false,
  equal: false,
)
class GameModel with _$GameModel {
  const GameModel._();

  const factory GameModel({
    //     @NotEmpty
    // required String bet;
    // required GameTime timeMode;
    // required int time;
    // required String ratingRangeMin;
    // required String ratingRangeMax;
    // required String ratingRange;
    required GameType mode,
    // required GameRecordMode recordMode;
    // required GameSide color;
  }) = _GameModel;

  factory GameModel.fromJson(Map<String, dynamic> json) =>
      _$GameModelFromJson(json);

  Game toEntity() {
    return Game();
  }
}
