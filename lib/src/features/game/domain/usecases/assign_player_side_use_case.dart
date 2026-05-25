import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

class AssignPlayerSideUseCase {
  const AssignPlayerSideUseCase();

  GameState call(GameState gameState, User? authUser) {
    if (authUser == null) {
      return gameState.copyWith(isSpectator: true, ownSide: null);
    }

    final players = [
      gameState.blackPlayerNickname,
      gameState.whitePlayerNickname,
    ];

    if (!players.contains(authUser.nickname)) {
      return gameState.copyWith(isSpectator: true, ownSide: null);
    }

    final GameSide ownSide = gameState.blackPlayerNickname == authUser.nickname
        ? .black
        : .white;

    return gameState.copyWith(isSpectator: false, ownSide: ownSide);
  }
}
