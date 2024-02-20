import 'dart:async';

import 'package:flutter/foundation.dart';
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
