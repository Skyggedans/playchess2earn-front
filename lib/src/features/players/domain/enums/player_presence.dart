/// A leaderboard player's coarse presence — mirrors the backend `PlayerPresence`.
///
/// All three values are produced: `PlayerService` reads live STOMP sessions
/// from `OnlinePresenceService`, calls a connected player who is in a game
/// PLAYING, and gates both against each player's `onlineVisibility` — a hidden
/// player reads OFFLINE to anybody their setting does not admit.
enum PlayerPresence { online, playing, offline }
