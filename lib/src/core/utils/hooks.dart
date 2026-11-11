import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';

/// Copy-to-clipboard with a transient "Copied ✓" that falls back after 1.6s.
///
/// Returns the flag and the copier. The timer is a real [Timer] so unmounting
/// mid-countdown cancels it: a `Future.delayed` here only looks equivalent —
/// `ignore()` suppresses the future's errors, it does not cancel the callback,
/// so the reset still ran and wrote to a disposed `ValueNotifier`.
(bool, void Function(String)) useCopied() {
  final hasCopied = useState(false);

  final copy = useCallback((String text) {
    unawaited(Clipboard.setData(ClipboardData(text: text)));

    hasCopied.value = true;
  }, const []);

  useEffect(() {
    if (!hasCopied.value) return null;

    final timer = Timer(const Duration(milliseconds: 1600), () {
      hasCopied.value = false;
    });

    return timer.cancel;
  }, [hasCopied.value]);

  return (hasCopied.value, copy);
}

void useInterval(VoidCallback callback, Duration delay) {
  final savedCallback = useRef(callback);

  savedCallback.value = callback;

  useEffect(() {
    if (delay == Duration.zero) {
      return () {};
    }

    final timer = Timer.periodic(delay, (_) => savedCallback.value());

    return timer.cancel;
  }, [delay]);
}

/// A clock that ticks, for anything rendering an elapsed time.
///
/// `DateTime.now()` in a `build` freezes at whatever the last rebuild happened
/// to be, so a "waiting 8m 43s" column only moves when something else moves it.
/// Rebuilds every [interval] and returns the current instant.
///
/// Read from `package:clock`, not `DateTime.now()`: under `flutter test` that
/// is the binding's own clock, which moves only when a test pumps time. A
/// countdown test used to race the wall clock for half a second and lost on a
/// slower CI machine (EG-729).
DateTime useNow([Duration interval = const Duration(seconds: 1)]) {
  final now = useState(clock.now());

  useInterval(() => now.value = clock.now(), interval);

  return now.value;
}

/// Whether this host hovers — the gate every hover-only reveal has to pass, so
/// that touch is not left looking at a control it can never bring out.
///
/// Three sources, least to most certain. A browser answers for itself
/// ([hostHasHoverPointer]); off the web nobody can be asked, so the desktop
/// platforms are taken at their word — a pointer is a given there even before
/// it has moved, and assuming otherwise would show every hover-revealed control
/// on the first frame and take it away the moment the mouse arrives. A mouse
/// Flutter has actually seen outranks both, and it is live: plug one into a
/// tablet and the reveals come back, unplug it and the controls stay out.
bool useHasHover() {
  final tracker = RendererBinding.instance.mouseTracker;

  // MouseTracker notifies exactly when mouseIsConnected flips.
  useListenable(tracker);

  return tracker.mouseIsConnected || (hostHasHoverPointer() ?? _isDesktopHost);
}

bool get _isDesktopHost => switch (defaultTargetPlatform) {
  .linux || .macOS || .windows => true,
  .android || .iOS || .fuchsia => false,
};

OverlayPortalController useOverlayPortalController() {
  return use(const _OverlayPortalControllerHook());
}

class _OverlayPortalControllerHook extends Hook<OverlayPortalController> {
  const _OverlayPortalControllerHook();

  @override
  _OverlayPortalControllerHookState createState() =>
      _OverlayPortalControllerHookState();
}

class _OverlayPortalControllerHookState
    extends HookState<OverlayPortalController, _OverlayPortalControllerHook> {
  late OverlayPortalController controller;

  @override
  void dispose() {
    controller.hide();

    super.dispose();
  }

  @override
  void initHook() {
    super.initHook();

    controller = OverlayPortalController();
  }

  @override
  OverlayPortalController build(BuildContext context) {
    return controller;
  }
}
