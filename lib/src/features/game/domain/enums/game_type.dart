/// How a board came to exist.
///
/// [tournament] is what an arena pairing is. It shipped on the backend with the
/// tournament module and was missing here, so `ty: "TOURNAMENT"` threw inside
/// the lobby model's `fromJson` — and because the game-state feed decodes that
/// lobby, the whole feed never emitted and the game page held on its loading
/// spinner forever. No tournament game was openable at all.
enum GameType { public, challenge, tournament }
