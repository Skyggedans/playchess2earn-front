// ignore_for_file: constant_identifier_names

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

// @Freezed(copyWith: false, equal: false,)
// class CreateGameApi() with _$CreateGameApi {
//   const factory CreateGameApi({
//         @NotEmpty
//     required String bet;
//     required GameTime timeMode;
//     required int time;
//     required String ratingRangeMin;
//     required String ratingRangeMax;
//     required String ratingRange;
//     required GameType mode;
//     required GameRecordMode recordMode;
//     required GameSide color;
//   }) = _$CreateGameApi;

//   factory CreateGameApi.fromJson(Map<String, dynamic> json) =>
//       _$CreateGameApiFromJson(json);
// }