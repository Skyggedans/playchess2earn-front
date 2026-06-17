import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';

abstract interface class SpectatorsRepository {
  /// The reliable initial snapshot fetched over REST on (re)load.
  Future<IList<Spectator>> fetchSnapshot();

  /// Live updates of the watching list over STOMP.
  Stream<IList<Spectator>> watch();
}
