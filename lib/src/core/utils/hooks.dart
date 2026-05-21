import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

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
