/// The Telegram Mini App bridge (`window.Telegram.WebApp`, EG-849).
///
/// This is the stub every non-web build compiles against: off the web there is
/// no Telegram, so nothing here does anything. The real bridge is
/// `telegram_bridge_web.dart`, picked by a conditional import.
library;

/// The signed launch data Telegram handed the Mini App, or null when the app
/// was not opened inside Telegram.
String? readTelegramInitData() => null;

/// Tells Telegram the app has drawn, so it drops its own placeholder, and
/// opens the Mini App to the full height.
void signalTelegramReady() {}

/// Shows or hides Telegram's own back button in its header.
void setTelegramBackButtonVisible({required bool isVisible}) {}

/// Calls [onPressed] whenever Telegram's back button is pressed.
void onTelegramBackButtonPressed(void Function() onPressed) {}
