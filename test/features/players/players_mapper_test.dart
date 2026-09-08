import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/players/data/mappers/players_mapper.dart';
import 'package:playchess2earn/src/features/players/data/models/players.dart';
import 'package:playchess2earn/src/features/players/data/models/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_presence.dart';

/// What survives the wire.
///
/// The mapper is generated, which is exactly why the hand-written pieces need
/// pinning: a renamed field (`following` → `isFollowing`), a converted enum and
/// a list that has to become an `IList` are all places where the generator will
/// happily produce something wrong-but-compiling.
void main() {
  PlayerModel model({
    PlayerModelPresence presence = PlayerModelPresence.ONLINE,
    double earned = 184500,
    double? avgStake = 100,
    String? currentGameId,
    bool following = false,
  }) => PlayerModel(
    id: 7,
    nickname: 'zugzwang_zoe',
    games: 3,
    wins: 2,
    draws: 0,
    losses: 1,
    winPct: 67,
    earned: earned,
    avgStake: avgStake,
    presence: presence,
    currentGameId: currentGameId,
    following: following,
  );

  test('every presence value maps, including idle', () {
    expect(
      playerModelToEntity(model(presence: .ONLINE)).presence,
      PlayerPresence.online,
    );
    expect(
      playerModelToEntity(model(presence: .IDLE)).presence,
      PlayerPresence.idle,
    );
    expect(
      playerModelToEntity(model(presence: .PLAYING)).presence,
      PlayerPresence.playing,
    );
    expect(
      playerModelToEntity(model(presence: .OFFLINE)).presence,
      PlayerPresence.offline,
    );
  });

  test('the money columns survive the crossing', () {
    final player = playerModelToEntity(model(earned: -240.5, avgStake: 25));

    expect(player.earned, -240.5);
    expect(player.avgStake, 25);
  });

  test('a player who never staked has no average, not a zero', () {
    expect(playerModelToEntity(model(avgStake: null)).avgStake, isNull);
  });

  test('the board to watch travels with a playing row', () {
    final player = playerModelToEntity(
      model(presence: .PLAYING, currentGameId: 'g1'),
    );

    expect(player.currentGameId, 'g1');
  });

  test('the renamed follow flag still maps', () {
    expect(playerModelToEntity(model(following: true)).isFollowing, isTrue);
  });

  test('joinedAt arrives as epoch millis and lands as a date', () {
    final player = playerModelToEntity(
      PlayerModel(
        id: 7,
        nickname: 'zugzwang_zoe',
        joinedAt: DateTime.utc(2019, 4, 2).millisecondsSinceEpoch,
        games: 0,
        wins: 0,
        draws: 0,
        losses: 0,
        winPct: 0,
        presence: .OFFLINE,
        following: false,
      ),
    );

    expect(player.joinedAt?.toUtc().year, 2019);
  });

  test('the weekly rail becomes an IList, with a derived win rate', () {
    final rail = playersTopEarnersModelToEntity(
      const PlayersTopEarnersModel(
        period: 'week',
        rows: [
          PlayerEarnerRowModel(
            rank: 1,
            userId: 7,
            nickname: 'Inventing_Invention',
            title: 'GM',
            country: 'NO',
            games: 14,
            wins: 10,
            earned: 5486,
            delta: 987,
          ),
        ],
      ),
    );

    expect(rail.period, 'week');
    expect(rail.rows, hasLength(1));
    expect(rail.rows.first.nickname, 'Inventing_Invention');
    // 10 of 14 → 71%, computed rather than sent so the two cannot disagree.
    expect(rail.rows.first.winPercent, 71);
  });

  test('an empty rail is an empty list, not a crash', () {
    final rail = playersTopEarnersModelToEntity(
      const PlayersTopEarnersModel(period: 'week'),
    );

    expect(rail.rows, isEmpty);
  });
}
