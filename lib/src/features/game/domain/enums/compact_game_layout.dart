/// How the game screen seats the players on a phone or a tablet — the two
/// layouts the responsive mockup runs on both tiers.
enum CompactGameLayout {
  /// The players around the board, as [split], on a phone and a tablet.
  auto,

  /// Both players in one header card above the board.
  stacked,

  /// The opponent above the board, the viewer below it.
  split,
}
