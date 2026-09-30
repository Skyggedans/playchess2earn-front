import 'dart:async';

import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'game_errors_provider.g.dart';

/// Game refusals the server addressed to this user alone.
///
/// Most refusals go to the game's own error topic, which both players and the
/// spectators read. A refusal about one player's stake does not — their
/// balance and play limits are nobody else's business — so the server sends
/// it to `/topic/user/{id}/game/errors` (GR-INTER-16). Subscribing to the
/// per-user topic is enough: the transport opens the companion `/errors`
/// subscription for every channel and pushes what arrives there onto the same
/// stream as an error, the way `chatErrors` reads the chat's.
@riverpod
Stream<StompException> gameErrors(Ref ref) {
  final userId = ref.watch(currentUserProvider).value?.id;

  if (userId == null) return const Stream.empty();

  final channel = ref.watch(
    authorizedStompChannelProvider('/topic/user/$userId/game'),
  );

  final controller = StreamController<StompException>.broadcast();

  final subscription = channel.stream.listen(
    // Nothing publishes data on this topic; only its errors are read.
    (_) {},
    onError: (Object error) {
      if (error is StompException) controller.add(error);
    },
  );

  ref.onDispose(() {
    subscription.cancel();
    controller.close();
  });

  return controller.stream;
}
