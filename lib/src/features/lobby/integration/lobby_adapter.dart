import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Public adapter: create [game] through the lobby — the backend places it in
/// the lobby's waiting list and broadcasts it over the lobby topic.
Future<Game> createLobbyGame(Ref ref, Game game) async {
  final created = await ref
      .read(createLobbyGameUseCaseProvider)
      .call(game: game);

  // The realtime frame puts the new row on the board's page, but the two reads
  // that describe the *whole* list — the viewer's own waiting game and the top
  // rows — are refetched, never merged. The your-position strip is drawn from
  // the first of them, and since the player now stays in the lobby to read the
  // confirmation, "added to the lobby at #5" would otherwise be said over a
  // lobby that showed them no place at all.
  ref.read(lobbyListRevisionProvider.notifier).bump();

  return created;
}

/// Public adapter: cancel the waiting lobby game [id] — the backend removes it
/// from the waiting list and broadcasts the removal over the lobby topic. Used
/// to abandon a table while it is still waiting for an opponent.
///
/// This is the only way to withdraw a game: the Cancel on its own board. The
/// lobby used to carry a second, unreachable one — `LobbyController.cancelGame`
/// had no caller anywhere — and a destructive action over money in escrow
/// belongs where the game itself is, not beside a Boost button.
Future<void> cancelLobbyGame(Ref ref, String id) async {
  await ref.read(cancelLobbyGameUseCaseProvider).call(id: id);

  // Same reason as [createLobbyGame]: the your-position strip and the top rows
  // are refetched rather than merged, so without this the strip for a game
  // that no longer exists can outlive it — offering a Boost on nothing.
  ref.read(lobbyListRevisionProvider.notifier).bump();
}
