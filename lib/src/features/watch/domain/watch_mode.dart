/// Whether the hub leads with a board or with the schedule.
enum WatchMode {
  /// Prime time: a featured board, a full grid, a busy rail.
  peak,

  /// The night lull: too few boards to lead with one, so what is on next takes
  /// over the top of the page.
  quiet,
}

/// Below this many live money boards the hub is having a quiet night. The
/// mockup's quiet scenario has two.
const int quietBoardsThreshold = 3;

WatchMode watchModeFor(int liveBoards) =>
    liveBoards < quietBoardsThreshold ? .quiet : .peak;
