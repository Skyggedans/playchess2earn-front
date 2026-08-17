import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/chat/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_chat_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// "Board N" is a slot, not a game.
///
/// The arena hands the lowest free board number to whichever pairing opens
/// next, so the tab has to be stored as a number and resolved to a game every
/// time it is read. Storing the game id instead would leave a reader parked on
/// a finished game's room while the tab still said "Board 1".
TournamentBoardPlayer player(String nickname) => TournamentBoardPlayer(
  userId: nickname.hashCode,
  nickname: nickname,
  rating: 1500,
  points: 0,
);

TournamentBoard board(int number, String gameId) => TournamentBoard(
  gameId: gameId,
  boardNumber: number,
  white: player('white$number'),
  black: player('black$number'),
  startedAt: DateTime(2026, 8, 17),
  isFinished: false,
);

void main() {
  ProviderContainer containerWith(List<TournamentBoard> boards) {
    final container = ProviderContainer(
      overrides: [
        tournamentBoardsProvider('arena-1').overrideWith((ref) async => boards),
      ],
    );

    addTearDown(container.dispose);

    return container;
  }

  Future<ChatRoom> roomFor(ProviderContainer container, {int? channel}) async {
    container.listen(tournamentBoardsProvider('arena-1'), (_, _) {});
    await container.read(tournamentBoardsProvider('arena-1').future);

    if (channel != null) {
      container
          .read(tournamentChatChannelProvider('arena-1').notifier)
          .select(channel);
    }

    return container.read(tournamentChatRoomProvider('arena-1'));
  }

  test('the default channel is the arena-wide room', () async {
    final container = containerWith([board(1, 'g-1')]);

    expect(await roomFor(container), const ChatRoom.tournament('arena-1'));
  });

  test("a board channel resolves to that game's spectators room", () async {
    // Not a room of its own: the spectators' room already exists for that game,
    // is already public, and already carries quotes, mutes and rate limits.
    final container = containerWith([board(1, 'g-1'), board(2, 'g-2')]);

    expect(
      await roomFor(container, channel: 2),
      const ChatRoom.spectators('g-2'),
    );
  });

  test('a board whose pairing has ended falls back to the arena', () async {
    // The number outlives the game. Rather than strand the reader on a finished
    // room, the rail goes back to the conversation that is still happening.
    final container = containerWith([board(3, 'g-3')]);

    expect(
      await roomFor(container, channel: 1),
      const ChatRoom.tournament('arena-1'),
    );
  });

  test(
    'the same board number after a re-pairing is a different room',
    () async {
      // THE reason the channel is stored as a number: board 1 is now two other
      // people, and the rail must follow the board, not the finished game.
      final first = containerWith([board(1, 'g-1')]);
      final second = containerWith([board(1, 'g-9')]);

      expect(
        await roomFor(first, channel: 1),
        const ChatRoom.spectators('g-1'),
      );
      expect(
        await roomFor(second, channel: 1),
        const ChatRoom.spectators('g-9'),
      );
    },
  );

  test('selecting All again returns to the arena', () async {
    final container = containerWith([board(1, 'g-1')]);

    await roomFor(container, channel: 1);

    container
        .read(tournamentChatChannelProvider('arena-1').notifier)
        .select(null);

    expect(
      container.read(tournamentChatRoomProvider('arena-1')),
      const ChatRoom.tournament('arena-1'),
    );
  });

  test('the rail offers at most two board channels', () {
    // An arena can have hundreds of boards; a tab strip is not a board list.
    expect(tournamentChatBoardChannels, 2);
  });
}
