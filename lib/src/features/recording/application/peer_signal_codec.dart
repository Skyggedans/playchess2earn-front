import 'dart:convert';

/// What one player's client tells the other's over the game room's data
/// channel — see `LiveKitPeerSignalChannel`.
sealed class PeerSignal {
  const PeerSignal();
}

/// Whether the sender muted the receiver on their own screen.
final class MutedYouSignal extends PeerSignal {
  const MutedYouSignal({required this.isMuted});

  final bool isMuted;

  @override
  bool operator ==(Object other) =>
      other is MutedYouSignal && other.isMuted == isMuted;

  @override
  int get hashCode => isMuted.hashCode;
}

/// The sender has just (re)joined and asks where things stand. A state sent
/// the moment the server admits a player can arrive before they are able to
/// receive anything, so the newcomer asks once its own connection is up.
final class HelloSignal extends PeerSignal {
  const HelloSignal();

  @override
  bool operator ==(Object other) => other is HelloSignal;

  @override
  int get hashCode => (HelloSignal).hashCode;
}

List<int> encodeMutedYou({required bool isMuted}) =>
    utf8.encode(jsonEncode({'mutedYou': isMuted}));

List<int> encodeHello() => utf8.encode(jsonEncode({'hello': true}));

/// The signal in [data], or null for anything that is not one of ours.
PeerSignal? decodePeerSignal(List<int> data) {
  try {
    final message = jsonDecode(utf8.decode(data));

    if (message is! Map) return null;

    if (message['mutedYou'] case final bool isMuted) {
      return MutedYouSignal(isMuted: isMuted);
    }

    if (message['hello'] == true) return const HelloSignal();
  } on FormatException {
    return null;
  }

  return null;
}
