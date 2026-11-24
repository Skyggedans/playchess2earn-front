/// The live support chat: our own Chatwoot (EG-787), embedded on the web.
///
/// The website token is public by design — it is what the widget's own script
/// tag carries on every page that embeds it — and it names the "Website"
/// inbox, not an account.
library;

/// Where the Chatwoot widget is served from.
const String supportChatOrigin = 'https://support.playinchess.com';

/// The "Website" inbox the widget writes into.
const String supportChatWebsiteToken = 'QEQ6BuKEFZ3kEkorqeS7xWGb';

/// Lifts the floating button over the phone tab bar (`MainTabBar`), which
/// takes the bottom of every window up to the phone breakpoint — 720 real
/// pixels, the CSS the browser applies — and would otherwise sit under it.
///
/// Here rather than in the web bridge so a test can read it.
const String supportBubblePhoneCss = '''
@media (max-width: 720px) {
  .woot-widget-bubble.woot-elements--right { bottom: 92px !important; }
}
''';

/// Whether the floating chat button shows on the page at [path].
///
/// Only where a question is likely and nothing is in play: the landing, the
/// lobby, the wallet and the settings. Everywhere else — a game, the puzzles,
/// a tournament board above all — it stays hidden, because on a phone it sits
/// over the board and pulls the eye during play. The chat is still one tap
/// away from the account menu there.
bool isSupportBubbleLocation(String path) =>
    path == '/' ||
    path == '/welcome' ||
    path == '/@me/wallet' ||
    path.startsWith('/wallet/') ||
    path == '/settings' ||
    path.startsWith('/settings/');

/// The widget on the page, as far as the app needs it.
abstract interface class SupportChatBridge {
  /// Opens the chat window, with [subject] noted on the conversation for the
  /// person answering.
  ///
  /// False when there is no chat to open — off the web, or the widget failed
  /// to load — so the caller can fall back to the mail.
  Future<bool> open({String? subject});

  /// Shows or hides the floating button. Remembered until the widget is
  /// ready, and never the reason the widget loads.
  void setBubbleVisible({required bool isVisible});
}
