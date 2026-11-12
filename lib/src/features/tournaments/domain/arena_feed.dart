import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// What a line in the arena's feed is about.
enum ArenaEventKind { newLeader, intoPlaces, streak, minutesLeft }

/// One thing that happened between two frames of the standings.
class ArenaEvent {
  const ArenaEvent({
    required this.kind,
    required this.at,
    this.nickname,
    this.rank,
    this.minutes,
  });

  final ArenaEventKind kind;

  /// The server's stamp on the frame that showed it.
  final DateTime at;
  final String? nickname;

  /// Where an [ArenaEventKind.intoPlaces] climb ended.
  final int? rank;

  /// How many minutes an [ArenaEventKind.minutesLeft] call announces.
  final int? minutes;
}

/// The marks on the clock worth saying aloud.
const _calledMinutes = [10, 5, 1];

/// What changed from [previous] to [next], as the feed would say it.
///
/// Read off two frames of the standings the arena already broadcasts, so the
/// feed needs no topic of its own and can never say something the table does
/// not also show. A frame carries the top rows only; a player who climbs in
/// from below them is reported as arriving, which is what happened.
///
/// [places] is how many places count: the paid ones, or a free arena's podium.
List<ArenaEvent> arenaEventsBetween(
  TournamentLiveStandings previous,
  TournamentLiveStandings next, {
  required int places,
}) {
  final at = next.serverNow;
  final before = {for (final row in previous.standings) row.userId: row};
  final leader = next.standings.firstOrNull;
  final oldLeader = previous.standings.firstOrNull;

  final isNewLeader =
      leader != null &&
      oldLeader != null &&
      leader.userId != oldLeader.userId &&
      leader.points > 0;

  final leftBefore = previous.endsAt.difference(previous.serverNow);
  final leftNow = next.endsAt.difference(next.serverNow);

  return [
    if (isNewLeader)
      ArenaEvent(kind: .newLeader, at: at, nickname: leader.nickname),
    // The first frame has nobody to compare with, and reporting every row of
    // it as a climb would open the feed with a lie.
    if (before.isNotEmpty)
      ...next.standings
          .where(
            (row) =>
                row.rank <= places &&
                row.points > 0 &&
                !(isNewLeader && row.userId == leader.userId) &&
                (before[row.userId]?.rank ?? places + 1) > places,
          )
          .map(
            (row) => ArenaEvent(
              kind: .intoPlaces,
              at: at,
              nickname: row.nickname,
              rank: row.rank,
            ),
          ),
    ...next.standings
        .where((row) => row.isOnFire && before[row.userId]?.isOnFire == false)
        .map(
          (row) => ArenaEvent(kind: .streak, at: at, nickname: row.nickname),
        ),
    ..._calledMinutes
        .where(
          (minutes) =>
              leftBefore > Duration(minutes: minutes) &&
              leftNow <= Duration(minutes: minutes) &&
              !leftNow.isNegative,
        )
        .map(
          (minutes) => ArenaEvent(kind: .minutesLeft, at: at, minutes: minutes),
        ),
  ];
}
