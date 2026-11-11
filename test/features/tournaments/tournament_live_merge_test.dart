import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/tournament_live_merge.dart';

import 'tournament_fixtures.dart';

/// Folding the arena's broadcast into the snapshot the page was built from.
///
/// The invariant every test here defends: the public topic is watchable by a
/// guest, so it may move the clock and the counts and nothing else. A merge
/// that rebuilds instead of folding is how the standings quietly lost their
/// titles and their follow state.
void main() {
  group('the tournament header', () {
    test('takes the clock and the counts from the frame', () {
      final merged = mergeTournamentLive(
        tournamentFixture(playerCount: 254, boardsLive: 23, chatOnline: 0),
        liveFrameFixture(playerCount: 300, boardsLive: 41, chatOnline: 12),
      );

      expect(merged.playerCount, 300);
      expect(merged.boardsLive, 41);
      expect(merged.chatOnline, 12);
      expect(merged.serverNow, fixtureNow.add(const Duration(minutes: 5)));
    });

    test('keeps a snapshot fetched after the frame was sent', () {
      // Joining refetches the tournament, and the refetch is then folded with
      // the last frame the socket delivered. That frame predates the join, so
      // it must not put the old count back: the page said "seeded #1 of 0"
      // over a list of one until it was reloaded (EG-724).
      final merged = mergeTournamentLive(
        tournamentFixture(playerCount: 1),
        liveFrameFixture(
          serverNow: fixtureNow.subtract(const Duration(seconds: 30)),
          playerCount: 0,
        ),
      );

      expect(merged.playerCount, 1);
      expect(merged.serverNow, fixtureNow);
    });

    test('lets a finished arena finish on screen', () {
      // The whole point of the exercise: a viewer used to sit on a running
      // header for an hour after the tournament had ended.
      final merged = mergeTournamentLive(
        tournamentFixture(),
        liveFrameFixture(status: .completed),
      );

      expect(merged.status, TournamentStatus.completed);
    });

    test('moves the derived countdowns because the stamp moved', () {
      // Asserted through the getters, not the fields: `untilEnd` is computed
      // from `serverNow`, so copying it by hand would be the bug.
      final merged = mergeTournamentLive(
        tournamentFixture(),
        liveFrameFixture(),
      );

      expect(merged.untilEnd, const Duration(minutes: 35));
    });

    test('leaves everything the topic is not allowed to carry', () {
      final snapshot = tournamentFixture(
        prize: 500,
        me: meFixture(prize: 120),
        inviteToken: 'secret',
        sponsorName: 'NORDWING',
      );

      final merged = mergeTournamentLive(snapshot, liveFrameFixture());

      expect(merged.prize.pool, 500);
      expect(merged.me?.prize, 120);
      expect(merged.inviteToken, 'secret');
      expect(merged.sponsorName, 'NORDWING');
    });

    test('ignores a frame addressed to another arena', () {
      final snapshot = tournamentFixture(playerCount: 254);

      final merged = mergeTournamentLive(
        snapshot,
        liveFrameFixture(id: 'somebody-else', playerCount: 9),
      );

      expect(merged, snapshot);
    });
  });

  group('the standings page', () {
    test('keeps the title and the follow state the frame cannot carry', () {
      // The reported bug, made executable: the row was rebuilt from the frame,
      // and every field the frame lacks silently became its default.
      final merged = mergeStandingsLive(
        standingsPageFixture(
          items: [
            standingFixture(
              userId: 7,
              title: 'GM',
              isFollowing: true,
              reputation: 90,
              prize: 250,
              place: 1,
              isMe: true,
            ),
          ],
        ),
        liveFrameFixture(standings: [liveRowFixture(userId: 7, points: 14)]),
      );

      final row = merged.items.single;

      expect(row.points, 14);
      expect(row.title, 'GM');
      expect(row.isFollowing, isTrue);
      expect(row.reputation, 90);
      expect(row.prize, 250);
      expect(row.place, 1);
      expect(row.isMe, isTrue);
    });

    test('a player who climbed in since the page was read still renders', () {
      final merged = mergeStandingsLive(
        standingsPageFixture(),
        liveFrameFixture(
          standings: [liveRowFixture(userId: 99, nickname: 'newcomer')],
        ),
      );

      expect(merged.items.single.nickname, 'newcomer');
      expect(merged.items.single.reputation, 0);
    });

    test('the field size comes from the frame, not the stale page', () {
      final merged = mergeStandingsLive(
        standingsPageFixture(total: 254),
        liveFrameFixture(playerCount: 300),
      );

      expect(merged.total, 300);
    });
  });

  group("the viewer's own channel", () {
    test('a rank event moves the standing and computes the delta', () {
      final merged = mergeTournamentMe(
        tournamentFixture(me: meFixture(rank: 6, points: 24)),
        _event(kind: .rank, rank: 4, points: 28),
      );

      expect(merged.me?.rank, 4);
      expect(merged.me?.points, 28);
      // Positive is upward — two places gained.
      expect(merged.me?.rankDelta, 2);
    });

    test('a settled event carries the prize the public topic may not', () {
      final merged = mergeTournamentMe(
        tournamentFixture(me: meFixture(rank: 4, prize: 0)),
        _event(kind: .settled, rank: 2, prize: 300),
      );

      expect(merged.me?.rank, 2);
      expect(merged.me?.prize, 300);
    });

    test('never writes the status, which the public frame owns', () {
      final merged = mergeTournamentMe(
        tournamentFixture(status: .running, me: meFixture()),
        _event(kind: .settled, rank: 2, prize: 300),
      );

      expect(merged.status, TournamentStatus.running);
    });

    test('a pairing is left to the board list, which survives a reload', () {
      final snapshot = tournamentFixture(me: meFixture());

      final merged = mergeTournamentMe(snapshot, _event(kind: .paired));

      expect(merged, snapshot);
    });

    test('an event for a viewer who has not entered changes nothing', () {
      final snapshot = tournamentFixture();

      final merged = mergeTournamentMe(snapshot, _event(kind: .rank, rank: 4));

      expect(merged, snapshot);
    });
  });
}

TournamentUserEvent _event({
  required TournamentUserEventKind kind,
  int? rank,
  int? points,
  double? prize,
}) => TournamentUserEvent(
  tournamentId: 'tourney000001',
  kind: kind,
  serverNow: fixtureNow,
  rank: rank,
  points: points,
  prize: prize,
);
