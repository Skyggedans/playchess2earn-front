/// How the game screen seats the players on a phone or a tablet — the two
/// layouts the responsive mockup runs on both tiers.
enum CompactGameLayout {
  /// Each tier as it always was: split on a phone, stacked on a tablet.
  auto,

  /// Both players in one header card above the board.
  stacked,

  /// The opponent above the board, the viewer below it.
  split,
}
