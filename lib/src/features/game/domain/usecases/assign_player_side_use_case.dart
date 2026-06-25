import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

class AssignPlayerSideUseCase {
  const AssignPlayerSideUseCase();

  GameState call(GameState gameState, User? authUser) {
    if (authUser == null) {
      return gameState.copyWith(isSpectator: true, ownSide: null);
    }

    // Once play starts the per-side nicknames are populated directly. Before
    // that — while the table is waiting for an opponent — only the lobby game
    // carries the seated creator, so fall back to it. This keeps the waiting
    // offerer recognised as a player (their controls and waiting room stay
    // visible) rather than misclassified as a spectator.
    final lobby = gameState.lobbyGame;

    final whiteNickname =
        gameState.whitePlayerNickname ?? lobby?.whitePlayer?.nickname;

    final blackNickname =
        gameState.blackPlayerNickname ?? lobby?.blackPlayer?.nickname;

    if (authUser.nickname == whiteNickname) {
      return gameState.copyWith(isSpectator: false, ownSide: .white);
    }

    if (authUser.nickname == blackNickname) {
      return gameState.copyWith(isSpectator: false, ownSide: .black);
    }

    return gameState.copyWith(isSpectator: true, ownSide: null);
  }
}
