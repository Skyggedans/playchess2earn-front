/// How much of a live board its card shows.
///
/// The same card serves two hosts, and they want different things from it: the
/// home feed leads with the prize and gives the board room, while the Watch hub
/// packs three to a row and cares more about how many boards fit than how big
/// each one is.
enum LiveCardDensity {
  /// The home page's "Live now" feed: roomier, prize spelled out.
  feed,

  /// The Watch hub grid: tighter paddings, pool and CTA on one footer row.
  grid,
}
