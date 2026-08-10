import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/matchmaking.dart';

/// The seeker's own pre-game channel.
///
/// Carries the same [MatchmakingStateModel] the REST calls answer with, because
/// the interesting transitions are the ones the other player causes — an offer
/// arriving, an opponent confirming, a game starting — and none of them are a
/// response to anything this client sent.
class MatchmakingRealtimeDataSource {
  const MatchmakingRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<MatchmakingStateModel> watchState() => _channel.stream.map(
    (data) => MatchmakingStateModel.fromJson(data as Map<String, dynamic>),
  );
}
