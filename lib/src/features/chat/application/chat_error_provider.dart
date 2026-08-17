import 'dart:async';

import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chat_error_provider.g.dart';

/// Refusals the server addressed to this user.
///
/// One provider rather than one per room, because the server addresses a chat
/// refusal to the sender rather than to the room: publishing "you are posting
/// too fast" to an arena would show one person's rejection to the whole field.
/// Subscribing to the per-user topic is enough — the transport creates the
/// companion `/errors` subscription for every channel it opens, and pushes what
/// arrives there onto the same stream as an error.
///
/// The stream carries refusals only; the room's messages travel on the room's
/// own channel.
@riverpod
Stream<StompException> chatErrors(Ref ref) {
  final userId = ref.watch(currentUserProvider).value?.id;

  if (userId == null) return const Stream.empty();

  final channel = ref.watch(
    authorizedStompChannelProvider('/topic/user/$userId/chat'),
  );

  final controller = StreamController<StompException>.broadcast();

  final subscription = channel.stream.listen(
    // Data on this topic is not a chat message — nothing publishes there — so
    // it is dropped rather than guessed at.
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
