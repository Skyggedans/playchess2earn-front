/// How the leaderboard is ordered. Both map to real backend-sortable columns;
/// the money / win-rate / activity sorts from the design need aggregate ordering
/// that the leaderboard endpoint doesn't support yet.
enum PlayersSort { rating, newest }
