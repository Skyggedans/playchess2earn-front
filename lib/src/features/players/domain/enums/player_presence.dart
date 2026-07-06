/// A leaderboard player's coarse presence — mirrors the backend `PlayerPresence`.
/// ONLINE is not produced by the backend yet (no global presence registry);
/// today only PLAYING and OFFLINE appear.
enum PlayerPresence { online, playing, offline }
