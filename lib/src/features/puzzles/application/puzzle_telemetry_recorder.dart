import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_focus_signals.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';

/// The ranges the server accepts (EG-821). A count past one would turn the
/// whole move into a 400, so a tab left open for days sends the ceiling.
const _maxBlurCount = 10000;
const _maxHiddenMs = 86400000;
const _maxPointerEvents = 100000;

/// Keeps the counts a paid move carries (EG-821), for the position on screen.
///
/// Everything is counted from the moment a position is shown and starts over
/// when a different one is: the server ties each move's signals to the ply it
/// was made on, so a count that ran across positions would blame one move for
/// another's glance away.
class PuzzleTelemetryRecorder {
  PuzzleTelemetryRecorder({
    required this._platform,
    this._isWebdriver = false,
    this._now = DateTime.now,
  });

  final PuzzleClientPlatform _platform;
  final bool _isWebdriver;
  final DateTime Function() _now;

  /// The position the counts belong to.
  (int, int)? _position;

  int _blurCount = 0;
  int _pointerEvents = 0;
  bool _hasHovered = false;

  /// Hidden time already closed off, for this position.
  Duration _hidden = Duration.zero;

  /// When the current hidden stretch began, while it lasts.
  DateTime? _hiddenSince;

  /// The position [ordinal] at [ply] is on screen. The same one shown again —
  /// a rejected move re-renders it — keeps its counts.
  void showPosition({required int ordinal, required int ply}) {
    final position = (ordinal, ply);

    if (position == _position) return;

    _position = position;
    _blurCount = 0;
    _pointerEvents = 0;
    _hasHovered = false;
    _hidden = Duration.zero;
    // Still out of sight: the new position's share starts now.
    _hiddenSince = _hiddenSince == null ? null : _now();
  }

  void recordFocus(PuzzleFocusEvent event) {
    switch (event) {
      case .blurred:
        _blurCount++;
      case .hidden:
        _hiddenSince ??= _now();
      case .visible:
        _hidden += _openHidden();
        _hiddenSince = null;
    }
  }

  /// A press, move or release of a pointer on the board.
  void recordPointer() => _pointerEvents++;

  /// A mouse over the board.
  void recordHover() => _hasHovered = true;

  /// What the move about to be sent carries.
  PuzzleMoveTelemetry snapshot({required PuzzleInputKind inputKind}) =>
      PuzzleMoveTelemetry(
        blurCount: _blurCount.clamp(0, _maxBlurCount),
        // A device clock set back mid-gap would otherwise report a negative.
        hiddenMs: (_hidden + _openHidden()).inMilliseconds.clamp(
          0,
          _maxHiddenMs,
        ),
        pointerEvents: _pointerEvents.clamp(0, _maxPointerEvents),
        hasHoveredBeforeMove: _hasHovered,
        inputKind: inputKind,
        isWebdriver: _isWebdriver,
        platform: _platform,
      );

  Duration _openHidden() {
    final since = _hiddenSince;

    return since == null ? Duration.zero : _now().difference(since);
  }
}

/// The platform this build is running on, as the server spells it.
///
/// Fuchsia is not a client anybody ships; it reads as the Linux it is closest
/// to rather than growing a value the server does not know.
PuzzleClientPlatform currentPuzzleClientPlatform() {
  if (kIsWeb) return .web;

  return switch (defaultTargetPlatform) {
    .android => .android,
    .iOS => .ios,
    .macOS => .macos,
    .windows => .windows,
    .linux || .fuchsia => .linux,
  };
}
