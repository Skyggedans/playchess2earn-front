/// How the leaderboard is ordered.
///
/// Every value is a column the backend can really order the *board* by, not
/// just a page of it: [earned], [winPct] and [games] come off the `player_stats`
/// read model, [rating] and [joined] off `users`. [wire] is the `?sort=`
/// property name, which is also the DTO field the column shows — so a caret on
/// "Total won" and the number under it can never mean different things.
enum PlayersSort {
  earned('earned'),
  rating('rating'),
  winPct('winPct'),
  games('games'),
  joined('joinedAt');

  const PlayersSort(this.wire);

  final String wire;
}

/// A board ordering: which column, which way.
///
/// Direction is separate from the key because the two controls disagree about
/// it — the dropdown always means "most first", only a header click can ask for
/// ascending.
typedef PlayersSorting = ({PlayersSort key, bool isAscending});

/// What the board opens on: the biggest winners first, per the design.
const PlayersSorting playersDefaultSorting = (key: .earned, isAscending: false);
