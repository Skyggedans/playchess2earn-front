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
