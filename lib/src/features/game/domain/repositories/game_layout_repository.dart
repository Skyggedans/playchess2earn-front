import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';

abstract interface class GameLayoutRepository {
  Future<CompactGameLayout> read();

  Future<void> write(CompactGameLayout layout);
}
