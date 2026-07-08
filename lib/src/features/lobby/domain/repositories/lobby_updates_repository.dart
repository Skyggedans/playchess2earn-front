import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Realtime half of the lobby: the STOMP-backed update streams. Kept separate
/// from [LobbyRepository] because these streams must re-subscribe when the
/// websocket reconnects (their provider watches the STOMP channel and rebuilds),
/// whereas the REST half must stay stable so an in-flight GET is not cancelled
/// by an unrelated reconnect.
abstract interface class LobbyUpdatesRepository {
  Stream<Game> watchFilteredUpdates(String topic);

  Stream<Game> watchUpdates();
}
