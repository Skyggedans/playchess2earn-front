import 'dart:async';
import 'dart:js_interop';

import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_focus_signals.dart';
import 'package:web/web.dart' as web;

/// The browser half, selected by a conditional import.
PuzzleFocusSignals createPlatformFocusSignals() => _BrowserFocusSignals();

/// The tab's visibility and the window's focus, straight from the DOM.
///
/// `visibilitychange` covers a switched tab and a minimised window; `blur`
/// covers another window or a devtools panel taking focus while the tab stays
/// visible — the analysis-tab-beside-the-board case.
class _BrowserFocusSignals implements PuzzleFocusSignals {
  _BrowserFocusSignals() {
    web.document.addEventListener('visibilitychange', _onVisibility);
    web.window.addEventListener('blur', _onBlur);
  }

  final _events = StreamController<PuzzleFocusEvent>.broadcast();

  late final JSFunction _onVisibility = ((web.Event _) {
    _events.add(web.document.visibilityState == 'hidden' ? .hidden : .visible);
  }).toJS;

  late final JSFunction _onBlur = ((web.Event _) {
    _events.add(.blurred);
  }).toJS;

  @override
  Stream<PuzzleFocusEvent> get events => _events.stream;

  @override
  bool get isWebdriver => web.window.navigator.webdriver;

  @override
  void dispose() {
    web.document.removeEventListener('visibilitychange', _onVisibility);
    web.window.removeEventListener('blur', _onBlur);
    unawaited(_events.close());
  }
}
