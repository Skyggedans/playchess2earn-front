import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// Tells [sink] the matched pattern of the page on screen — `/game/:id`, not
/// `/game/9je9uqI5` — on every navigation, so a report can say where without
/// saying which. Returns a disposer that detaches the listener.
///
/// The pattern rather than the location because two routes carry one-time
/// secrets in the path (`/reset-password/:token`, `/emailconfirm/:token`) and
/// a report is stored for a month. A URL that matched nothing has no pattern
/// and is skipped, the way the SEO observer skips it.
///
/// [sink] hears about a change a microtask after it, not during: the delegate
/// notifies from inside `Router.didChangeDependencies` on the first frame —
/// while the tree is building — and a sink that writes riverpod state there
/// trips riverpod's build-phase guard, which would then be the first error
/// the reporter ever reports.
VoidCallback attachCurrentRouteUpdates(
  GoRouter router,
  void Function(String pattern) sink,
) {
  final delegate = router.routerDelegate;
  var isDetached = false;

  void onChanged() {
    final matches = delegate.currentConfiguration;

    if (matches.isEmpty) return;

    final pattern = matches.fullPath;

    scheduleMicrotask(() {
      if (isDetached) return;

      sink(pattern);
    });
  }

  onChanged();
  delegate.addListener(onChanged);

  return () {
    isDetached = true;
    delegate.removeListener(onChanged);
  };
}
