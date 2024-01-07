import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lobby_repository_provider.g.dart';

@riverpod
LobbyRepository lobbyRepository(LobbyRepositoryRef ref) {
  final stompChannel = ref.watch(lobbyChannelProvider);

  return LobbyRepository(ref, stompChannel: stompChannel);
}
