import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

// Folding a live broadcast into the REST snapshot the page was built from.
//
// One operation at three scales — the tournament, the viewer's own row, the
// standings page — sharing one rule: the broadcast is partial and the snapshot
// owns the money. The arena topic is watchable by a guest, so it carries no
// prize, no entry fee and no pairing; anything not listed here belongs to the
// snapshot and must survive untouched.
//
// Pure so they are tested rather than reasoned about inside a widget, in the
// shape of `mergeLive` in the watch feature.

/// The seven fields the public frame is allowed to move.
///
/// Refreshing [Tournament.serverNow] is what makes `untilStart`, `untilEnd` and
/// `isLateJoinOpen` true again — those are derived, so they come along for
/// free and must not be copied by hand.
Tournament mergeTournamentLive(
  Tournament snapshot,
  TournamentLiveStandings frame,
) {
  // A frame for another arena reaching this one would rewrite the header with
  // a stranger's clock. Cheap to rule out, impossible to debug if it happens.
  if (frame.id != snapshot.id) return snapshot;

  // A frame stamped before the snapshot is older news. The page refetches the
  // tournament after a join and folds the refetch with the last frame the
  // socket delivered, which predates the join — and that put the old player
  // count back over the new one (EG-724).
  if (frame.serverNow.isBefore(snapshot.serverNow)) return snapshot;

  return snapshot.copyWith(
    status: frame.status,
    serverNow: frame.serverNow,
    startsAt: frame.startsAt,
    endsAt: frame.endsAt,
    playerCount: frame.playerCount,
    boardsLive: frame.boardsLive,
    chatOnline: frame.chatOnline,
  );
}

/// Folds one event from the viewer's own channel into their standing.
///
/// The private channel is the only place a prize may travel, which is why this
/// is a separate function from [mergeTournamentLive] rather than another branch
/// of it. It never touches [Tournament.status]: the public frame owns that, and
/// two writers for one field is how a page ends up disagreeing with itself.
Tournament mergeTournamentMe(Tournament snapshot, TournamentUserEvent event) {
  final me = snapshot.me;

  if (me == null || event.tournamentId != snapshot.id) return snapshot;

  return switch (event.kind) {
    .rank => snapshot.copyWith(
      me: me.copyWith(
        rank: event.rank ?? me.rank,
        points: event.points ?? me.points,
        isOnFire: event.isOnFire ?? me.isOnFire,
        // The server defines this as the same subtraction, and the client is
        // holding both numbers already. Null when there is no previous rank to
        // have moved from — the first finished game.
        rankDelta: _delta(me.rank, event.rank),
      ),
    ),
    // Deliberately leaves `pointsToPrizeZone` and `prizeChance` alone: the wire
    // does not carry them, and a stale estimate beats an invented one.
    .settled => snapshot.copyWith(
      me: me.copyWith(
        rank: event.rank ?? me.rank,
        prize: event.prize ?? me.prize,
      ),
    ),
    // Pairing is resolved from the board list, which survives a reload; see
    // `tournamentBoardByUser`.
    .paired || .unknown => snapshot,
  };
}

int? _delta(int? previous, int? next) =>
    previous == null || next == null ? null : previous - next;

/// Overlays a live frame's rows onto the page the server sorted.
///
/// The frame carries only what a guest may see, so each row is folded into the
/// one the REST page already holds rather than rebuilt from scratch. Rebuilding
/// is what silently dropped the title, the follow state and the reputation:
/// a field left out of a constructor call looks like nothing at all.
TournamentStandingsPage mergeStandingsLive(
  TournamentStandingsPage page,
  TournamentLiveStandings frame,
) {
  final byUser = {for (final row in page.items) row.userId: row};

  return TournamentStandingsPage(
    items: frame.standings.map((row) {
      final known = byUser[row.userId];

      return known?.copyWith(
            rank: row.rank,
            nickname: row.nickname,
            rating: row.rating,
            points: row.points,
            gamesPlayed: row.gamesPlayed,
            isOnFire: row.isOnFire,
            lastScores: row.lastScores,
            avatarUrl: row.avatarUrl,
          ) ??
          // Somebody who climbed into the top rows after this page was fetched.
          // Their reputation, prize and follow state are genuinely unknown here
          // rather than being dropped — the next page read fills them in.
          TournamentStanding(
            rank: row.rank,
            userId: row.userId,
            nickname: row.nickname,
            rating: row.rating,
            reputation: 0,
            points: row.points,
            gamesPlayed: row.gamesPlayed,
            isOnFire: row.isOnFire,
            lastScores: row.lastScores,
            prize: 0,
            isMe: false,
            avatarUrl: row.avatarUrl,
          );
    }).toList(),
    total: frame.playerCount,
    page: page.page,
    size: page.size,
    paidPlaces: page.paidPlaces,
    serverNow: frame.serverNow,
  );
}
