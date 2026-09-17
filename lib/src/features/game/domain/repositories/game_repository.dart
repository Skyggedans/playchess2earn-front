import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';

abstract interface class GameRepository {
  Future<Game> getById(String id);

  Stream<GameState> watchState();

  /// Asks the server to publish the game's full state again on [watchState].
  void requestSnapshot();
}
