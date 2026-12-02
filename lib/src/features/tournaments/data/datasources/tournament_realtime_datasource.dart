import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/tournaments/data/models/tournaments.dart';

/// The live scoreboard for one tournament.
///
/// Public by design — a guest may watch a running arena — which is why nothing
/// on this topic is one player's business. A prize, an entry fee or a pairing
/// would be visible to the whole field.
class TournamentRealtimeDataSource {
  const TournamentRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  /// The topic actually subscribed to — the seam a destination test reads.
  String get destination => _channel.destination;

  Stream<TournamentStandingsStompModel> watchStandings() => _channel.stream.map(
    (data) =>
        TournamentStandingsStompModel.fromJson(data as Map<String, dynamic>),
  );
}

/// What the signed-in player is told about their own arena: that a board is
/// open, where they now stand, what they were paid.
class TournamentUserRealtimeDataSource {
  const TournamentUserRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  /// The topic actually subscribed to — the seam a destination test reads.
  String get destination => _channel.destination;

  Stream<TournamentUserStompModel> watchMe() => _channel.stream.map(
    (data) => TournamentUserStompModel.fromJson(data as Map<String, dynamic>),
  );
}

/// The reactions of everyone watching one arena, as the names the server sent.
///
/// Public, like the scoreboard: a frame says what was felt and not by whom.
class TournamentReactionsRealtimeDataSource {
  const TournamentReactionsRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  /// The topic actually subscribed to — the seam a destination test reads.
  String get destination => _channel.destination;

  Stream<Object?> watchKinds() =>
      _channel.stream.map((data) => (data as Map<String, dynamic>)['kind']);
}

/// The crowd's "who wins?" counts on every board of one arena.
///
/// Public, like the scoreboard: a frame is the counts of one board after a
/// vote, and never says whose vote it was.
class TournamentVotesRealtimeDataSource {
  const TournamentVotesRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  /// The topic actually subscribed to — the seam a destination test reads.
  String get destination => _channel.destination;

  Stream<BoardVoteTallyModel> watchTallies() => _channel.stream.map(
    (data) => BoardVoteTallyModel.fromJson(data as Map<String, dynamic>),
  );
}
