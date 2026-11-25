import 'dart:js_interop';

/// `window.Telegram`, which `telegram-web-app.js` defines. `index.html` loads
/// that script only for a Telegram launch, so on the open web this is
/// undefined and every call below is a no-op.
@JS('Telegram')
external _Telegram? get _telegram;

extension type _Telegram._(JSObject _) implements JSObject {
  @JS('WebApp')
  external _WebApp? get webApp;
}

extension type _WebApp._(JSObject _) implements JSObject {
  external String? get initData;

  external void ready();

  external void expand();

  @JS('BackButton')
  external _BackButton? get backButton;
}

extension type _BackButton._(JSObject _) implements JSObject {
  external void show();

  external void hide();

  external void onClick(JSFunction callback);
}

_WebApp? get _webApp {
  try {
    return _telegram?.webApp;
  } catch (_) {
    return null;
  }
}

/// The signed launch data, or null outside Telegram. The script defines
/// `WebApp` in any browser, with an empty `initData`, so emptiness — not
/// presence — is what says "not a Telegram launch".
String? readTelegramInitData() {
  final initData = _webApp?.initData;

  return initData == null || initData.isEmpty ? null : initData;
}

void signalTelegramReady() {
  final webApp = _webApp;

  if (webApp == null) return;

  webApp.ready();
  webApp.expand();
}

void setTelegramBackButtonVisible({required bool isVisible}) {
  final button = _webApp?.backButton;

  if (button == null) return;

  isVisible ? button.show() : button.hide();
}

void onTelegramBackButtonPressed(void Function() onPressed) {
  _webApp?.backButton?.onClick(onPressed.toJS);
}
