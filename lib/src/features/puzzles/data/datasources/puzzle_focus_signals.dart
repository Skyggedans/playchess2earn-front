import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_focus_signals_native.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_focus_signals_web.dart'
    as platform;

/// One change in whether the solver is looking at the puzzle.
enum PuzzleFocusEvent {
  /// The window or app lost focus — another window, tab or app was picked.
  blurred,

  /// The page or app went out of sight.
  hidden,

  /// It came back into sight.
  visible,
}

/// Where the solve screen learns that the player looked away (EG-821).
///
/// Focus and visibility only: nothing here can read a keystroke, the screen
/// or another app. A browser reports `visibilitychange` and the window's
/// `blur`, and `navigator.webdriver` when automation drives it; an app reports
/// its lifecycle.
abstract interface class PuzzleFocusSignals {
  /// Every focus change from now until [dispose].
  Stream<PuzzleFocusEvent> get events;

  /// Whether the browser says automation is driving it; false in an app.
  bool get isWebdriver;

  void dispose();
}

/// The signals of the platform this build runs on.
PuzzleFocusSignals createPuzzleFocusSignals() =>
    platform.createPlatformFocusSignals();
