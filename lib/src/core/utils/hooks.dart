import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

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
DateTime useNow([Duration interval = const Duration(seconds: 1)]) {
  final now = useState(DateTime.now());

  useInterval(() => now.value = DateTime.now(), interval);

  return now.value;
}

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
