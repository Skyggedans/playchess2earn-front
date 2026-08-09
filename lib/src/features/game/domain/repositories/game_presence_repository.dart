import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';

abstract interface class GamePresenceRepository {
  /// Live changes to who is connected to the game.
  Stream<GamePresence> watch();
}
