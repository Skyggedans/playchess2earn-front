// Public cross-feature surface for direct challenges — waiting lobby games of
// the challenge type aimed at the signed-in user. Consumers: the profile
// Overview rail renders the pending list and accepts/declines from it; the
// notifications feature refreshes the list when challenge notifications
// arrive over STOMP or a challenge is resolved from the bell.
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:playchess2earn/src/features/lobby/application/providers.dart'
    show IncomingChallengesController, incomingChallengesControllerProvider;

/// Refetch the signed-in user's pending incoming challenges.
void refreshIncomingChallenges(Ref ref) =>
    ref.invalidate(incomingChallengesControllerProvider);
