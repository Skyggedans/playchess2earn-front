/// The browser's own "send this on the way out", where there is a browser.
///
/// Selected by a conditional import (`if (dart.library.js_interop)`), the way
/// `core/utils/platform.dart` and `core/seo/seo_head.dart` are. This is the
/// native half: an app binary is not torn down mid-request by a reload, so
/// there is nothing to register and nothing to send, and the ordinary flush
/// keeps the queue.
library;

/// Registers [onHidden] for the moment the page is about to be discarded.
///
/// Returns the call that takes the listener off again. A no-op here.
void Function() whenPageHidden(void Function() onHidden) => () {};

/// Hands [body] to the browser to deliver after the page is gone.
///
/// `text/plain` on purpose: a beacon must be a simple request, because a page
/// that is unloading cannot answer a CORS preflight — which is why the server
/// parses this content type by hand.
///
/// False means nothing was queued and the caller still owns [body].
bool sendTextBeacon(String url, String body) => false;
