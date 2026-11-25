import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/core/telegram/telegram_bridge.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/telegram/telegram_bridge_web.dart';

/// Drives Telegram's own header back button inside the Mini App (EG-849),
/// where there is no browser back: shown whenever the router can pop, and a
/// press pops. Returns a disposer that detaches the listener.
///
/// Telegram keeps the press handler for the life of the page, so the handler
/// checks [GoRouter.canPop] itself rather than trusting the button's state.
VoidCallback attachTelegramBackButton(GoRouter router) {
  final delegate = router.routerDelegate;

  void onChanged() => setTelegramBackButtonVisible(isVisible: router.canPop());

  onTelegramBackButtonPressed(() {
    if (router.canPop()) router.pop();
  });

  onChanged();
  delegate.addListener(onChanged);

  return () => delegate.removeListener(onChanged);
}
