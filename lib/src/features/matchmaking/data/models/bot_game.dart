// ignore_for_file: constant_identifier_names

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'bot_game.freezed.dart';
part 'bot_game.g.dart';

/// Mirrors the backend's bot level (EG-883).
enum BotGameModelLevel { EASY, MEDIUM, HARD }

/// `POST /bot-games`: a game against the computer. Travels outward only.
///
/// The terms carry exactly the names, types and units of
/// [MatchmakingSearchRequest] — the variant and time-limit enums, the side,
/// and `time` / `timeIncrement` in milliseconds — so the game keeps the time
/// control and side of the search that found nobody. No stake: bots play
/// free games only.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class BotGameRequest with _$BotGameRequest {
  const factory BotGameRequest({
    required GameModelVariant variant,
    required GameModelTimeLimit timeLimit,
    required GameModelSideSelection side,
    @Default(0) int time,
    @Default(0) int timeIncrement,
    required BotGameModelLevel level,
  }) = _BotGameRequest;
}

/// The `201` answer: the game just created.
@Freezed(copyWith: false, equal: false)
abstract class BotGameModel with _$BotGameModel {
  const factory BotGameModel({required String gameId}) = _BotGameModel;

  factory BotGameModel.fromJson(Map<String, dynamic> json) =>
      _$BotGameModelFromJson(json);
}
