// Public cross-feature surface for direct challenges — waiting lobby games of
// the challenge type, aimed at the signed-in user (incoming) or sent by them
// (outgoing). Consumers: the profile Overview rail renders the incoming list
// and accepts/declines from it; the players board marks a player already
// challenged as "Sent" and withdraws from there; the notifications feature
// refreshes both lists when challenge notifications arrive over STOMP or a
// challenge is resolved from the bell.
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:playchess2earn/src/features/lobby/application/providers.dart'
    show
        IncomingChallengesController,
        OutgoingChallengesController,
        incomingChallengesControllerProvider,
        outgoingChallengeToProvider,
        outgoingChallengesControllerProvider;

/// Refetch the signed-in user's pending incoming challenges.
void refreshIncomingChallenges(Ref ref) =>
    ref.invalidate(incomingChallengesControllerProvider);

/// Refetch the signed-in user's own challenges still waiting for an answer.
void refreshOutgoingChallenges(Ref ref) =>
    ref.invalidate(outgoingChallengesControllerProvider);

/// Whether [error] is the server turning away a second challenge to a player
/// who has not answered the first (EG-800).
///
/// The code is the answer; the sentence is the same refusal from a server that
/// predates the code, which says nothing else with it.
bool isChallengeAlreadySent(Object error) =>
    apiErrorCodeOf(error) == 'CHALLENGE_ALREADY_SENT' ||
    apiErrorMessageOf(error) == 'Challenge is already created';
