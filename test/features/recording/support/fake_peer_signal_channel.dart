import 'dart:async';

import 'package:playchess2earn/src/features/recording/domain/peer_signal_channel.dart';

/// The data channel to the opponent, minus LiveKit: records what was sent and
/// lets a test play the opponent's side.
class FakePeerSignalChannel implements PeerSignalChannel {
  final sent = <bool>[];

  final _mutedYou = StreamController<bool>.broadcast();
  final _peerJoined = StreamController<void>.broadcast();

  @override
  Stream<bool> get mutedYou => _mutedYou.stream;

  @override
  Stream<void> get peerJoined => _peerJoined.stream;

  @override
  Future<void> sendMutedYou({required bool isMuted}) async => sent.add(isMuted);

  @override
  void dispose() {}

  /// The opponent says they muted (or unmuted) this player.
  void peerSays({required bool isMuted}) => _mutedYou.add(isMuted);

  /// The opponent (re)joined the room.
  void peerJoins() => _peerJoined.add(null);
}
