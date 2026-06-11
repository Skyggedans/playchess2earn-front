import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Public adapter: create [game] through the lobby — the backend places it in
/// the lobby's waiting list and broadcasts it over the lobby topic.
Future<Game> createLobbyGame(Ref ref, Game game) =>
    ref.read(lobbyRepositoryProvider).createGame(game);
