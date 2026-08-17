import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_chat_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// Who the arena rail offers for @mention.
///
/// The boards in play and the top of the standings — both already loaded by the
/// page, so this costs no request — rather than the whole field, which in an
/// arena can be a thousand people.
TournamentBoardPlayer boardPlayer(String nickname, {int rating = 1500}) =>
    TournamentBoardPlayer(
      userId: nickname.hashCode,
      nickname: nickname,
      rating: rating,
      points: 0,
      avatarUrl: 'https://example.test/$nickname.png',
    );

TournamentBoard board(int number, String white, String black) =>
    TournamentBoard(
      gameId: 'g-$number',
      boardNumber: number,
      white: boardPlayer(white),
      black: boardPlayer(black),
      startedAt: DateTime(2026, 8, 17),
      isFinished: false,
    );

TournamentStanding standing(String nickname, int rank) => TournamentStanding(
  rank: rank,
  userId: nickname.hashCode,
  nickname: nickname,
  rating: 2100,
  reputation: 80,
  points: 10,
  gamesPlayed: 5,
  isOnFire: false,
  lastScores: const [],
  prize: 0,
  isMe: false,
);

TournamentStandingsPage page(List<TournamentStanding> items) =>
    TournamentStandingsPage(
      items: items,
      total: items.length,
      page: 0,
      size: 25,
      paidPlaces: 3,
      serverNow: DateTime(2026, 8, 17),
    );

void main() {
  ProviderContainer containerWith({
    List<TournamentBoard> boards = const [],
    List<TournamentStanding> standings = const [],
  }) {
    final container = ProviderContainer(
      overrides: [
        tournamentBoardsProvider('arena-1').overrideWith((ref) async => boards),
        tournamentStandingsProvider(
          'arena-1',
          0,
        ).overrideWith((ref) async => page(standings)),
      ],
    );

    addTearDown(container.dispose);

    return container;
  }

  Future<List<String>> nicknames(ProviderContainer container) async {
    await container.read(tournamentBoardsProvider('arena-1').future);
    await container.read(tournamentStandingsProvider('arena-1', 0).future);

    return container
        .read(tournamentChatMentionCandidatesProvider('arena-1'))
        .map((candidate) => candidate.nickname)
        .toList();
  }

  test('it offers the players on the boards in play', () async {
    final container = containerWith(boards: [board(1, 'anna', 'boris')]);

    expect(await nicknames(container), containsAll(['anna', 'boris']));
  });

  test('it offers the top of the standings', () async {
    final container = containerWith(standings: [standing('clara', 1)]);

    expect(await nicknames(container), contains('clara'));
  });

  test('somebody both playing and leading appears once', () async {
    // The leader is usually also on board one; two entries would be two
    // identical rows in the autocomplete.
    final container = containerWith(
      boards: [board(1, 'anna', 'boris')],
      standings: [standing('anna', 1), standing('clara', 2)],
    );

    final result = await nicknames(container);

    expect(result.where((n) => n == 'anna'), hasLength(1));
    expect(result, containsAll(['anna', 'boris', 'clara']));
  });

  test('a board player keeps their avatar and rating', () async {
    // The autocomplete row shows both; dropping them silently would leave the
    // suggestion list looking half-loaded.
    final container = containerWith(boards: [board(1, 'anna', 'boris')]);

    await container.read(tournamentBoardsProvider('arena-1').future);
    await container.read(tournamentStandingsProvider('arena-1', 0).future);

    final anna = container
        .read(tournamentChatMentionCandidatesProvider('arena-1'))
        .firstWhere((candidate) => candidate.nickname == 'anna');

    expect(anna.rating, 1500);
    expect(anna.avatarUrl, isNotNull);
  });

  test('an empty arena offers nobody rather than throwing', () async {
    expect(await nicknames(containerWith()), isEmpty);
  });
}
