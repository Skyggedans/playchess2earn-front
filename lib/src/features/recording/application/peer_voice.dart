import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/recording/application/livekit_peer_signal_channel.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/peer_signal_channel.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'peer_voice.g.dart';

/// Whether this viewer should hear [nickname]'s microphone: not while they hid
/// the feeds — the panel promises Hide "muted both feeds" — and not once they
/// muted that player.
bool isRemoteAudioAllowed({
  required bool isHidden,
  required Set<String> mutedNicknames,
  required String? nickname,
}) => !isHidden && !mutedNicknames.contains(nickname);

/// The players this viewer silenced on their own screen, by nickname.
///
/// Local, like Hide: the opponent keeps publishing and the recording keeps
/// their sound. Keyed by game rather than by room, so a mute outlives the new
/// LiveKit room each round of a rematch gets.
@riverpod
class MutedPlayers extends _$MutedPlayers {
  @override
  Set<String> build(String gameId) => const {};

  void toggle(String nickname) => state = state.contains(nickname)
      ? state.where((muted) => muted != nickname).toSet()
      : {...state, nickname};
}

/// The private line to [peerNickname] in this game's room.
@riverpod
PeerSignalChannel peerSignalChannel(
  Ref ref,
  String gameId,
  String peerNickname,
) {
  final room = ref.watch(
    recordingRoomProvider(gameId).select((roomState) => roomState.room),
  );

  final channel = LiveKitPeerSignalChannel(room, peerNickname);

  ref.onDispose(channel.dispose);

  return channel;
}

/// Whether [peerNickname] muted this player on their screen — and, while
/// watched, the sending half: this player's own mute of them goes out whenever
/// it changes, and again whenever they join, because a data message is not
/// kept anywhere for a client that was not there to receive it.
@riverpod
class MutedByPeer extends _$MutedByPeer {
  @override
  bool build(String gameId, String peerNickname) {
    final channel = ref.watch(peerSignalChannelProvider(gameId, peerNickname));

    bool isPeerMuted() =>
        ref.read(mutedPlayersProvider(gameId)).contains(peerNickname);

    ref.listen(
      mutedPlayersProvider(
        gameId,
      ).select((muted) => muted.contains(peerNickname)),
      (_, isMuted) => unawaited(channel.sendMutedYou(isMuted: isMuted)),
    );

    final subscriptions = [
      channel.mutedYou.listen((isMuted) => state = isMuted),
      // Said either way: a reloaded page may still show a "muted you" from
      // before, and only a fresh answer clears it.
      channel.peerJoined.listen(
        (_) => unawaited(channel.sendMutedYou(isMuted: isPeerMuted())),
      ),
    ];

    ref.onDispose(() {
      for (final subscription in subscriptions) {
        unawaited(subscription.cancel());
      }
    });

    if (isPeerMuted()) unawaited(channel.sendMutedYou(isMuted: true));

    return false;
  }
}
