import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Public adapter: create [game] through the lobby — the backend places it in
/// the lobby's waiting list and broadcasts it over the lobby topic.
Future<Game> createLobbyGame(Ref ref, Game game) =>
    ref.read(createLobbyGameUseCaseProvider).call(game: game);

/// Public adapter: cancel the waiting lobby game [id] — the backend removes it
/// from the waiting list and broadcasts the removal over the lobby topic. Used
/// to abandon a table while it is still waiting for an opponent.
Future<void> cancelLobbyGame(Ref ref, String id) =>
    ref.read(cancelLobbyGameUseCaseProvider).call(id: id);
