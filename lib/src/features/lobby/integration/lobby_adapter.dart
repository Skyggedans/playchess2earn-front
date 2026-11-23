import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Public adapter: create [game] through the lobby — the backend places it in
/// the lobby's waiting list and broadcasts it over the lobby topic.
///
/// [screenCapable] is the creator's declaration for a recorded game — whether
/// this browser can share a whole screen. Null, for an unrecorded game,
/// declares nothing.
///
/// The revision is bumped through the container, taken before the request: the
/// callers are use-case providers nothing listens to, disposed long before a
/// real request returns, and their [ref] throws when used after that. The
/// server had created the game and the form said it could not (EG-722).
Future<Game> createLobbyGame(Ref ref, Game game, {bool? screenCapable}) async {
  final container = ref.container;

  final created = await ref
      .read(createLobbyGameUseCaseProvider)
      .call(game: game, screenCapable: screenCapable);

  // The realtime frame puts the new row on the board's page, but the two reads
  // that describe the *whole* list — the viewer's own waiting game and the top
  // rows — are refetched, never merged. The your-position strip is drawn from
  // the first of them, and since the player now stays in the lobby to read the
  // confirmation, "added to the lobby at #5" would otherwise be said over a
  // lobby that showed them no place at all.
  container.read(lobbyListRevisionProvider.notifier).bump();

  // A challenge is listed under "Waiting for an answer" and marks its player
  // "Sent" on the players board, both read from the sender's outgoing list.
  if (game.type == .challenge) {
    container.invalidate(outgoingChallengesControllerProvider);
  }

  return created;
}

/// Public adapter: seat the caller in the lobby game [id] and return the
/// started game — how a challenge is accepted from outside the lobby.
///
/// [screenCapable] is the joiner's declaration for a recorded game, sent as
/// the accept's query parameter; null, for an unrecorded game, sends nothing.
///
/// The repository is held for the length of the call, as [cancelLobbyGame]
/// holds it. The bell accepts from wherever the player is in the app, often
/// with no lobby page keeping the repository up, and a repository nothing
/// listens to is disposed at the next frame — its cancel token taking the
/// accept with it.
Future<Game> acceptLobbyGame(Ref ref, String id, {bool? screenCapable}) async {
  final container = ref.container;
  final repository = ref.listen(lobbyRepositoryProvider, (_, _) {});
  final Game accepted;

  try {
    accepted = await ref
        .read(acceptLobbyGameUseCaseProvider)
        .call(id: id, screenCapable: screenCapable);
  } finally {
    repository.close();
  }

  // Same reason as [createLobbyGame]: the accepted game leaves the waiting
  // list, and the your-position strip and the top rows are refetched rather
  // than merged.
  container.read(lobbyListRevisionProvider.notifier).bump();

  return accepted;
}

/// Public adapter: cancel the waiting lobby game [id] — the backend removes it
/// from the waiting list and broadcasts the removal over the lobby topic. Used
/// to abandon a table while it is still waiting for an opponent.
///
/// This is the only way to withdraw a game: the Cancel on its own board. The
/// lobby used to carry a second, unreachable one — `LobbyController.cancelGame`
/// had no caller anywhere — and a destructive action over money in escrow
/// belongs where the game itself is, not beside a Boost button.
///
/// The repository is held for the length of the call. A held capture grant
/// withdraws its table from wherever the player is in the app, often with no
/// lobby page keeping the repository up, and a repository nothing listens to
/// is disposed at the next frame — its cancel token taking the DELETE with it.
Future<void> cancelLobbyGame(Ref ref, String id) async {
  final container = ref.container;
  final repository = ref.listen(lobbyRepositoryProvider, (_, _) {});

  try {
    await ref.read(cancelLobbyGameUseCaseProvider).call(id: id);
  } finally {
    repository.close();
  }

  // Same reason as [createLobbyGame]: the your-position strip and the top rows
  // are refetched rather than merged, so without this the strip for a game
  // that no longer exists can outlive it — offering a Boost on nothing.
  container.read(lobbyListRevisionProvider.notifier).bump();
}

/// Public adapter: what became of the lobby game [id] — still waiting,
/// accepted, or canceled — or null when the server answers 404 and no longer
/// knows it.
///
/// Holds a subscription on the use case for the length of the call. Asked from
/// a keepAlive provider with nothing else reading the lobby, a bare `ref.read`
/// would let the autoDispose chain go at the next frame and cancel the GET.
///
/// A game the server returned without a status is not gone, so it reads as
/// still waiting.
Future<LobbyStatus?> lobbyGameStatus(Ref ref, String id) async {
  final useCase = ref.listen(getLobbyGameUseCaseProvider, (_, _) {});

  try {
    final game = await useCase.read().call(id: id);

    return game.status ?? .waiting;
  } catch (error) {
    if (isNotFoundError(error)) return null;

    rethrow;
  } finally {
    useCase.close();
  }
}
