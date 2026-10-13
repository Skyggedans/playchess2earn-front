import 'dart:async';

import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/application/peer_signal_codec.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/peer_signal_channel.dart';

/// [PeerSignalChannel] over the game's LiveKit room: a reliable data message
/// on its own topic, addressed to the opponent's identity alone, so neither
/// spectators nor the recording see it.
class LiveKitPeerSignalChannel implements PeerSignalChannel {
  LiveKitPeerSignalChannel(this._room, this._peerNickname) {
    _listener = _room.createListener()
      ..on<DataReceivedEvent>(_onData)
      ..on<ParticipantConnectedEvent>((event) {
        if (_isPeer(event.participant)) _peerJoined.add(null);
      })
      // This player joining — a new round's room, a reload — finds the
      // opponent already there, with no join of theirs to answer: say where
      // things stand, and ask them to, now that this side can hear back.
      ..on<RoomConnectedEvent>((_) {
        unawaited(_publish(encodeHello()));
        _peerJoined.add(null);
      });
  }

  static const _topic = 'pc2e.voice';

  final Room _room;
  final String _peerNickname;
  late final EventsListener<RoomEvent> _listener;

  final _mutedYou = StreamController<bool>.broadcast();
  final _peerJoined = StreamController<void>.broadcast();

  @override
  Stream<bool> get mutedYou => _mutedYou.stream;

  @override
  Stream<void> get peerJoined => _peerJoined.stream;

  @override
  Future<void> sendMutedYou({required bool isMuted}) =>
      _publish(encodeMutedYou(isMuted: isMuted));

  /// Sends [data] to the opponent alone; nothing while they are not here.
  Future<void> _publish(List<int> data) async {
    final peer = recordingParticipantFor(_room, _peerNickname);
    final local = _room.localParticipant;

    if (peer == null || local == null || identical(peer, local)) return;

    try {
      await local.publishData(
        data,
        reliable: true,
        destinationIdentities: [peer.identity],
        topic: _topic,
      );
    } catch (_) {
      // Best effort: the room may be going away. The next join says it again.
    }
  }

  @override
  void dispose() {
    unawaited(_listener.dispose());
    unawaited(_mutedYou.close());
    unawaited(_peerJoined.close());
  }

  bool _isPeer(Participant? participant) =>
      participant != null &&
      recordingParticipantFor(_room, _peerNickname)?.identity ==
          participant.identity;

  void _onData(DataReceivedEvent event) {
    if (event.topic != _topic || !_isPeer(event.participant)) return;

    switch (decodePeerSignal(event.data)) {
      case MutedYouSignal(:final isMuted):
        _mutedYou.add(isMuted);
      // The opponent just (re)joined and asks: answer as to a join.
      case HelloSignal():
        _peerJoined.add(null);
      case null:
        break;
    }
  }
}
