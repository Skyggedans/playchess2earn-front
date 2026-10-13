import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/recording/application/peer_voice.dart';

import 'support/fake_peer_signal_channel.dart';

const _gameId = 'g1';
const _peer = 'qwerty56';

/// A container whose data channel to [_peer] is [channel], with the "muted
/// you" state already being watched — as the player's own tile watches it.
ProviderContainer _container(FakePeerSignalChannel channel) {
  final container = ProviderContainer(
    overrides: [
      peerSignalChannelProvider(_gameId, _peer).overrideWithValue(channel),
    ],
  );

  addTearDown(container.dispose);

  container.listen(mutedByPeerProvider(_gameId, _peer), (_, _) {});

  return container;
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('isRemoteAudioAllowed', () {
    test('plays a player nobody silenced', () {
      expect(
        isRemoteAudioAllowed(
          isHidden: false,
          mutedNicknames: const {},
          nickname: _peer,
        ),
        isTrue,
      );
    });

    test('Hide silences every feed, as the panel says it does', () {
      // "You muted both feeds on your screen only" — and their sound kept
      // playing.
      expect(
        isRemoteAudioAllowed(
          isHidden: true,
          mutedNicknames: const {},
          nickname: _peer,
        ),
        isFalse,
      );
    });

    test('a muted player is silenced, the other one is not', () {
      expect(
        isRemoteAudioAllowed(
          isHidden: false,
          mutedNicknames: const {_peer},
          nickname: _peer,
        ),
        isFalse,
      );
      expect(
        isRemoteAudioAllowed(
          isHidden: false,
          mutedNicknames: const {_peer},
          nickname: 'you',
        ),
        isTrue,
      );
    });
  });

  test('muting the opponent here tells them, and unmuting does too', () async {
    final channel = FakePeerSignalChannel();
    final container = _container(channel);

    container.read(mutedPlayersProvider(_gameId).notifier).toggle(_peer);
    await _settle();
    container.read(mutedPlayersProvider(_gameId).notifier).toggle(_peer);
    await _settle();

    expect(channel.sent, [true, false]);
    expect(container.read(mutedPlayersProvider(_gameId)), isEmpty);
  });

  test('the opponent saying they muted this player is shown', () async {
    final channel = FakePeerSignalChannel();
    final container = _container(channel);

    channel.peerSays(isMuted: true);
    await _settle();

    expect(container.read(mutedByPeerProvider(_gameId, _peer)), isTrue);

    channel.peerSays(isMuted: false);
    await _settle();

    expect(container.read(mutedByPeerProvider(_gameId, _peer)), isFalse);
  });

  test('an opponent who rejoins is told again that they are muted', () async {
    // A rematch round gets a new LiveKit room, and a data message is not
    // stored anywhere: an opponent who joins after it was sent never got it.
    final channel = FakePeerSignalChannel();
    final container = _container(channel);

    container.read(mutedPlayersProvider(_gameId).notifier).toggle(_peer);
    await _settle();
    channel.peerJoins();
    await _settle();

    expect(channel.sent, [true, true]);
  });

  test('an opponent who rejoins is told they are heard, too', () async {
    // Their own page may have been reloaded with a stale "muted you" from
    // before: whatever the answer is, it is said again on every join.
    final channel = FakePeerSignalChannel();

    _container(channel);

    channel.peerJoins();
    await _settle();

    expect(channel.sent, [false]);
  });

  test(
    'a channel set up while the opponent is muted says so at once',
    () async {
      final channel = FakePeerSignalChannel();
      final container = ProviderContainer(
        overrides: [
          peerSignalChannelProvider(_gameId, _peer).overrideWithValue(channel),
        ],
      );

      addTearDown(container.dispose);

      container.read(mutedPlayersProvider(_gameId).notifier).toggle(_peer);
      container.listen(mutedByPeerProvider(_gameId, _peer), (_, _) {});
      await _settle();

      expect(channel.sent, [true]);
    },
  );
}
