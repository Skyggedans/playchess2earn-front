import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';

abstract interface class SpectatorsRepository {
  /// The reliable initial snapshot fetched over REST on (re)load.
  Future<GameAudience> fetchSnapshot();

  /// Live updates of the watching list over STOMP.
  Stream<GameAudience> watch();
}
