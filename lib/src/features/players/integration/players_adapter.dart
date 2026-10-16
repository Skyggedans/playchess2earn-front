import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player_suggestion.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:playchess2earn/src/features/players/domain/entities/player_suggestion.dart'
    show PlayerSuggestion;

/// How many suggestions a picker draws.
const playerSuggestionCount = 8;

/// Public adapter: the players whose nickname matches [query], at most
/// [playerSuggestionCount] of them.
///
/// Consumer: the sponsor team dialog, which names a person to add by nickname.
Future<List<PlayerSuggestion>> searchPlayerNicknames(
  Ref ref,
  String query,
) async {
  // Keep the repository (and its CancelToken, cancelled when it is disposed)
  // alive for the whole call: the use case below is only read, and nothing
  // else holds the repository, so it would be disposed under the request.
  ref.watch(playersRepositoryProvider);

  final players = await ref.read(getPlayersUseCaseProvider)(
    pageNumber: 0,
    pageSize: playerSuggestionCount,
    filter: PlayerFilter(search: query),
  );

  return players.page.content
      .map(
        (player) => PlayerSuggestion(
          nickname: player.nickname,
          avatarUrl: player.avatarUrl,
        ),
      )
      .toList();
}
