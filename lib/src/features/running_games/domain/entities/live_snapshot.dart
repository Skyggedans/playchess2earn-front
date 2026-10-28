/// How many boards the public live-games snapshot can carry.
///
/// Mirrors the backend's `LiveGamesService.TOP_GAMES_LIMIT`. It matters to the
/// client because a snapshot of exactly this length is a floor on the number
/// of live boards rather than the number itself: the platform may be running
/// ten times as many, and only the pulse frame knows how many.
const int liveSnapshotCap = 30;
