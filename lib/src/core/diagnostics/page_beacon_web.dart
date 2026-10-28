import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Registers [onHidden] for the moment the page is about to be discarded.
///
/// Two events, because neither is enough on its own. `pagehide` is the one a
/// desktop browser fires on a reload or a close; a mobile browser may never
/// fire it at all and only ever reports `visibilitychange` as the tab is put
/// away and the page frozen. Both lead to the same flush, which is safe to run
/// twice: a queue already sent is empty.
///
/// Not `beforeunload`: it is unreliable, it is ignored on mobile, and a
/// listener on it costs the page its place in the back/forward cache.
void Function() whenPageHidden(void Function() onHidden) {
  void onEvent(web.Event event) {
    if (event.type == 'visibilitychange' &&
        web.document.visibilityState != 'hidden') {
      return;
    }

    onHidden();
  }

  final listener = onEvent.toJS;

  web.window.addEventListener('pagehide', listener);
  web.document.addEventListener('visibilitychange', listener);

  return () {
    web.window.removeEventListener('pagehide', listener);
    web.document.removeEventListener('visibilitychange', listener);
  };
}

/// Hands [body] to the browser to deliver after the page is gone.
///
/// A bare string body makes this a simple request — `text/plain;charset=UTF-8`
/// — so it needs no CORS preflight, which a page that is already unloading
/// could not answer. The server parses that content type by hand for exactly
/// this call.
///
/// False means the browser queued nothing: the data is over its budget (~64 KB
/// per page) or beacons are unavailable, and the caller still owns [body].
bool sendTextBeacon(String url, String body) =>
    web.window.navigator.sendBeacon(url, body.toJS);
