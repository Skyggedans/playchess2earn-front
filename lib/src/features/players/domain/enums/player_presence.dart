/// A leaderboard player's coarse presence — mirrors the backend `PlayerPresence`.
///
/// [playing] beats [online]: a connected player at a board reads as playing,
/// never as both. [idle] is connected with nothing arriving from them for the
/// server's idle window.
///
/// [playing] is public — the Watch hub already broadcasts every running board
/// with both nicknames — while [online] and [idle] are gated per viewer by each
/// player's online-visibility setting, so a player who hides theirs reads
/// [offline] to anybody their setting does not admit.
enum PlayerPresence { online, idle, playing, offline }
