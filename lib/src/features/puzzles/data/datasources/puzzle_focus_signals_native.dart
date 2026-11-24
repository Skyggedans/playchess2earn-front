import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_focus_signals.dart';

/// The app half, selected by a conditional import: an app has no tabs and no
/// automation flag, but its lifecycle says when it stops being in front.
PuzzleFocusSignals createPlatformFocusSignals() => _LifecycleFocusSignals();

class _LifecycleFocusSignals implements PuzzleFocusSignals {
  _LifecycleFocusSignals() {
    // A Dart-only caller with no widgets binding — a unit test of the
    // controller — gets a quiet stream rather than a crash: there is no
    // lifecycle to watch there.
    try {
      _listener = AppLifecycleListener(
        onInactive: () => _events.add(.blurred),
        onHide: () => _events.add(.hidden),
        onShow: () => _events.add(.visible),
      );
    } catch (_) {
      _listener = null;
    }
  }

  final _events = StreamController<PuzzleFocusEvent>.broadcast();

  AppLifecycleListener? _listener;

  @override
  Stream<PuzzleFocusEvent> get events => _events.stream;

  @override
  bool get isWebdriver => false;

  @override
  void dispose() {
    _listener?.dispose();
    unawaited(_events.close());
  }
}
