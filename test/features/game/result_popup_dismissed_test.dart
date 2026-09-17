import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

const _gameId = 'g1';

/// The frames a finished board sends, in the order a player meets them.
class _FeedController extends GameStateFeed {
  final frames = StreamController<GameState>();

  @override
  Stream<GameState> build(String gameId) => frames.stream;
}

/// A drawn board seen by white ("you"), unless [isSpectator].
GameState _finished({
  bool rematchOffered = false,
  String? offerNickname,
  bool isSpectator = false,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 16, 17, 35),
  status: .drawn,
  currentRoundNumber: 1,
  ownSide: isSpectator ? null : .white,
  isSpectator: isSpectator,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'them',
  rematchOffered: rematchOffered,
  offerNickname: offerNickname,
);

Future<void> _settle() async {
  for (final _ in Iterable<int>.generate(3)) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late _FeedController feed;
  late ProviderContainer container;

  setUp(() {
    feed = _FeedController();
    container = ProviderContainer(
      overrides: [gameStateFeedProvider(_gameId).overrideWith(() => feed)],
    );
    addTearDown(container.dispose);
    addTearDown(feed.frames.close);
    container.listen(resultPopupDismissedProvider(_gameId), (_, _) {});
  });

  bool dismissed() => container.read(resultPopupDismissedProvider(_gameId));

  void dismiss() =>
      container.read(resultPopupDismissedProvider(_gameId).notifier).dismiss();

  test('the card stays away once dismissed', () async {
    feed.frames.add(_finished());
    await _settle();

    dismiss();

    // An evaluation or any other frame of the same finished board changes
    // nothing: the player closed the card and it must stay closed.
    feed.frames.add(_finished());
    await _settle();

    expect(dismissed(), isTrue);
  });

  test('an incoming rematch offer raises the card again', () async {
    feed.frames.add(_finished());
    await _settle();

    dismiss();

    // The opponent's offer keeps the finished status; the only place with
    // Accept and Decline is the card the player just closed — without this
    // the pair was stuck until one of them reloaded.
    feed.frames.add(_finished(rematchOffered: true, offerNickname: 'them'));
    await _settle();

    expect(dismissed(), isFalse);
  });

  test('my own offer does not bring the card back on me', () async {
    feed.frames.add(_finished());
    await _settle();

    dismiss();

    // The info bar's Rematch sent it; there is nothing on the card for the
    // offerer to do but wait.
    feed.frames.add(_finished(rematchOffered: true, offerNickname: 'you'));
    await _settle();

    expect(dismissed(), isTrue);
  });

  test('a spectator is not asked to answer an offer', () async {
    feed.frames.add(_finished(isSpectator: true));
    await _settle();

    dismiss();

    feed.frames.add(
      _finished(isSpectator: true, rematchOffered: true, offerNickname: 'them'),
    );
    await _settle();

    expect(dismissed(), isTrue);
  });

  test('the next round starts with the card away', () async {
    feed.frames.add(_finished(rematchOffered: true, offerNickname: 'them'));
    await _settle();

    dismiss();

    feed.frames.add(
      GameState(
        id: _gameId,
        receivedAt: DateTime(2026, 9, 16, 17, 36),
        status: .started,
        currentRoundNumber: 2,
      ),
    );
    await _settle();

    expect(dismissed(), isFalse);
  });
}
