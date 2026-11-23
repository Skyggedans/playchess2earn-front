import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:playchess2earn/src/core/support/support_chat.dart';
import 'package:web/web.dart' as web;

/// The bridge for this platform: the Chatwoot widget, loaded on first need.
SupportChatBridge createSupportChatBridge() => _ChatwootBridge();

/// How long an "open" waits for a widget that is still loading before the
/// caller falls back to the mail.
const _readyTimeout = Duration(seconds: 6);

/// Lifts the floating button over the phone tab bar (`MainTabBar`), which
/// takes the bottom of every window up to the phone breakpoint — 720 real
/// pixels, the CSS the browser applies — and would otherwise sit under it.
const _tabBarClearance = '''
@media (max-width: 720px) {
  .woot-widget-bubble.woot-elements--right { bottom: 92px !important; }
}
''';

@JS('chatwootSDK')
external _ChatwootSdk? get _sdk;

@JS(r'$chatwoot')
external _Chatwoot? get _chatwoot;

extension type _ChatwootSdk._(JSObject _) implements JSObject {
  external void run(_RunOptions options);
}

extension type _RunOptions._(JSObject _) implements JSObject {
  external factory _RunOptions({String websiteToken, String baseUrl});
}

extension type _Chatwoot._(JSObject _) implements JSObject {
  external void toggle(String state);

  external void toggleBubbleVisibility(String visibility);

  external void setCustomAttributes(JSObject attributes);
}

class _ChatwootBridge implements SupportChatBridge {
  Completer<bool>? _ready;
  bool _isBubbleVisible = false;

  @override
  Future<bool> open({String? subject}) async {
    final isReady = await _load().timeout(
      _readyTimeout,
      onTimeout: () => false,
    );

    final chat = _chatwoot;

    if (!isReady || chat == null) return false;

    if (subject != null && subject.isNotEmpty) {
      chat.setCustomAttributes(
        {'support_subject': subject}.jsify()! as JSObject,
      );
    }

    chat.toggle('open');

    return true;
  }

  @override
  void setBubbleVisible({required bool isVisible}) {
    _isBubbleVisible = isVisible;

    final ready = _ready;

    if (ready == null) {
      // A page with the button is the one reason to fetch the widget early;
      // a page without it never pays for the script.
      if (isVisible) unawaited(_load());

      return;
    }

    if (ready.isCompleted) _applyBubble();
  }

  void _applyBubble() =>
      _chatwoot?.toggleBubbleVisibility(_isBubbleVisible ? 'show' : 'hide');

  Future<bool> _load() {
    final existing = _ready;

    if (existing != null) return existing.future;

    final ready = Completer<bool>();

    _ready = ready;

    void onReady(web.Event _) {
      _applyBubble();

      if (!ready.isCompleted) ready.complete(true);
    }

    web.window.addEventListener('chatwoot:ready', onReady.toJS);

    web.window.setProperty(
      'chatwootSettings'.toJS,
      {
        'position': 'right',
        'type': 'standard',
        'hideMessageBubble': !_isBubbleVisible,
      }.jsify(),
    );

    final style = web.HTMLStyleElement()..textContent = _tabBarClearance;

    web.document.head?.append(style);

    final script = web.HTMLScriptElement()
      ..src = '$supportChatOrigin/packs/js/sdk.js'
      ..async = true
      ..defer = true;

    script
      ..onload = ((web.Event _) => _sdk?.run(
        _RunOptions(
          websiteToken: supportChatWebsiteToken,
          baseUrl: supportChatOrigin,
        ),
      )).toJS
      ..onerror = ((web.Event _) {
        // Blocked by an extension or the host is down: give the next attempt
        // a fresh start, and send this one to the mail.
        _ready = null;
        script.remove();

        if (!ready.isCompleted) ready.complete(false);
      }).toJS;

    web.document.body?.append(script);

    return ready.future;
  }
}
