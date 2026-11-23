import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/core/support/support_chat.dart';

/// Tells [sink] whether the floating chat button belongs on the page on
/// screen, on every navigation (see [isSupportBubbleLocation]). Returns a
/// disposer that detaches the listener.
///
/// The location rather than the pattern: the wallet is one tab of
/// `/@me/:tab`, and only that tab carries the button.
VoidCallback attachSupportBubbleUpdates(
  GoRouter router,
  void Function({required bool isVisible}) sink,
) {
  final delegate = router.routerDelegate;

  void onChanged() {
    final matches = delegate.currentConfiguration;

    if (matches.isEmpty) return;

    sink(isVisible: isSupportBubbleLocation(matches.uri.path));
  }

  onChanged();
  delegate.addListener(onChanged);

  return () => delegate.removeListener(onChanged);
}
