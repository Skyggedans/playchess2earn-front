import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';

part 'game_state.freezed.dart';

@Freezed(
  fromJson: false,
  toJson: false,
)
class GameState with _$GameState {
  const factory GameState({
    String? id,
    String? blackPlayerNickname,
    String? offerNickname,
    Duration? timeWhitePlayer,
    Duration? timeBlackPlayer,
    Duration? time,
    Duration? timeIncrement,
    String? whitePlayerNickname,
    String? fen,
    GameSide? currentSide,
    GameTimeLimit? gameTime,
    Game? lobbyGame,
    List<Move>? moves,
    GameStatus? status,
    GameSide? winnerSide,
  }) = _GameState;
}
