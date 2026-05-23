import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

abstract interface class GameRepository {
  Future<Game> getById(String id);

  Stream<GameState> watchState();
}
