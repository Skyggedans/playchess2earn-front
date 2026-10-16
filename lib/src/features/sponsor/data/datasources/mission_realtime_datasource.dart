import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';

/// What the signed-in player is told about their own missions as it happens.
class MissionRealtimeDataSource {
  const MissionRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  /// The topic actually subscribed to — the seam a destination test reads.
  String get destination => _channel.destination;

  Stream<MissionPushModel> watch() => _channel.stream.map(
    (data) => MissionPushModel.fromJson(data as Map<String, dynamic>),
  );
}
