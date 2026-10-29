import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Public adapter: leave the matchmaking queue, or withdraw from an offer on
/// the table. Used by recording when the screen share a Full search was granted
/// stops while it is still looking.
///
/// The repository is held for the length of the call: the caller is a
/// keepAlive provider, and a repository nothing listens to is disposed at the
/// next frame, its cancel token taking the request down with it.
Future<void> leaveMatchmaking(Ref ref) async {
  final repository = ref.listen(matchmakingRepositoryProvider, (_, _) {});

  try {
    await ref.read(cancelMatchmakingUseCaseProvider).call();
  } finally {
    repository.close();
  }
}
