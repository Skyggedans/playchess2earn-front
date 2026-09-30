// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/game/application/game_errors_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

const _me = User(id: 7, nickname: 'alex', rating: 1500);

/// The server's error frame for a refusal, as the transport hands it over.
StompFrame _refusal(String code, String message) => StompFrame(
  command: 'MESSAGE',
  body: jsonEncode({'code': code, 'message': message}),
);

void main() {
  late ProviderContainer container;
  late List<StompException> refusals;

  setUp(() async {
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _me),
        // A never-activated client: no socket opens, but every channel is
        // built for its destination and takes frames handed to it.
        authorizedChanneledStompClientProvider.overrideWith((ref) {
          final client = ChanneledStompClient(
            'ws://localhost/test',
            startConnected: false,
          );

          ref.onDispose(client.dispose);

          return client;
        }),
      ],
    );
    addTearDown(container.dispose);

    refusals = [];

    container.listen(gameErrorsProvider, (_, next) {
      final refusal = next.value;

      if (refusal != null) refusals.add(refusal);
    });

    await container.read(currentUserProvider.future);
    await pumpEventQueue();
  });

  test(
    "GR-INTER-16: a stake refusal is read from the player's own topic",
    () async {
      // The server sends it to /topic/user/{id}/game/errors — the companion of
      // this channel — and to nobody else; the game's shared error topic,
      // which the opponent and the spectators read, never carries it.
      container
          .read(authorizedStompChannelProvider('/topic/user/7/game'))
          .onRxError(_refusal('STAKE_REFUSED', 'Insufficient funds'));
      await pumpEventQueue();

      expect(refusals.map((r) => r.code), [StompErrorCode.stakeRefused]);
    },
  );

  test('every refusal on the topic is passed on, in order', () async {
    final channel = container.read(
      authorizedStompChannelProvider('/topic/user/7/game'),
    );

    channel
      ..onRxError(_refusal('OPPONENT_STAKE_REFUSED', 'Your opponent cannot'))
      ..onRxError(_refusal('STAKE_REFUSED', 'Daily loss limit reached'));
    await pumpEventQueue();

    expect(refusals.map((r) => r.code), [
      StompErrorCode.opponentStakeRefused,
      StompErrorCode.stakeRefused,
    ]);
  });
}
