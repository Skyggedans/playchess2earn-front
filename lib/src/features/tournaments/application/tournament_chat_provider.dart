import 'package:playchess2earn/src/features/chat/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tournament_chat_provider.g.dart';

/// How many board channels the rail offers beside "All".
///
/// Two, matching the design. An arena can hold hundreds of boards and a tab
/// strip is not a board list — the boards block below is.
const tournamentChatBoardChannels = 2;

/// Which channel the arena rail is showing: null for the arena-wide room, or a
/// board number.
///
/// Stored as a **board number** rather than a game id on purpose. A board is a
/// recycled slot: when the pairing on it finishes the allocator hands the number
/// to two different players. Keeping the number means the tab keeps pointing at
/// "board two", which is what the person clicked; keeping a game id would leave
/// them reading a finished game's room.
@riverpod
class TournamentChatChannelNotifier extends _$TournamentChatChannelNotifier {
  @override
  int? build(String tournamentId) => null;

  void select(int? boardNumber) => state = boardNumber;
}

/// The room the arena rail is currently showing.
///
/// "Board N" resolves to the spectators' room of the game on that board rather
/// than to a room of its own. That room already exists, is already public, and
/// already carries reply-quotes, mutes and rate limits through the same code —
/// and it gives the one invariant a per-board room could not: what you are
/// reading is always about the game you are watching.
///
/// A provider rather than an inline construction so the value is memoised.
/// Riverpod families key on equality, and building a fresh room every frame
/// would open a fresh subscription every frame.
@riverpod
ChatRoom tournamentChatRoom(Ref ref, String tournamentId) {
  final selected = ref.watch(tournamentChatChannelProvider(tournamentId));

  if (selected == null) return ChatRoom.tournament(tournamentId);

  final boards = ref.watch(tournamentBoardsProvider(tournamentId)).value;

  final board = boards
      ?.where((board) => board.boardNumber == selected)
      .firstOrNull;

  // The board finished and its number is gone from the list — fall back to the
  // arena rather than stranding the reader on a dead room.
  if (board == null) return ChatRoom.tournament(tournamentId);

  return ChatRoom.spectators(board.gameId);
}

/// People the arena rail offers for @mention.
///
/// The current boards' players and the top of the standings, deduplicated. Both
/// sets are already loaded by the page, so this costs no extra request, and
/// between them they cover who the room is actually talking about. Everyone else
/// is covered by [ChatInput]'s own merge of people who have posted.
///
/// Deliberately not the whole field: an arena holds up to a thousand players and
/// a thousand-entry autocomplete is neither useful nor cheap.
@riverpod
List<ChatMentionCandidate> tournamentChatMentionCandidates(
  Ref ref,
  String tournamentId,
) {
  final boards = ref.watch(tournamentBoardsProvider(tournamentId)).value ?? [];

  final standings = ref
      .watch(tournamentStandingsProvider(tournamentId, 0))
      .value
      ?.items;

  final byNickname = <String, ChatMentionCandidate>{};

  for (final board in boards) {
    for (final player in [board.white, board.black]) {
      byNickname[player.nickname] = ChatMentionCandidate(
        nickname: player.nickname,
        avatarUrl: player.avatarUrl,
        rating: player.rating,
      );
    }
  }

  for (final standing in standings ?? const <TournamentStanding>[]) {
    byNickname.putIfAbsent(
      standing.nickname,
      () => ChatMentionCandidate(
        nickname: standing.nickname,
        avatarUrl: standing.avatarUrl,
        rating: standing.rating,
      ),
    );
  }

  return byNickname.values.toList();
}
