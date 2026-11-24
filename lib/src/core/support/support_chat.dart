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

/// The floating button on a phone: lifted over the tab bar (`MainTabBar`),
/// which takes the bottom of every window up to the phone breakpoint — 720
/// real pixels, the CSS the browser applies — and would otherwise sit under
/// it; and drawn at 48 px tucked 10 px from the edge rather than Chatwoot's
/// 64 at 20, because at full size it covered the lobby rows' stake and Join
/// and the create form's REC chip (EG-826). The glyph inside, and the close
/// cross drawn in its place while the chat is open, are re-centred for the
/// smaller box — on a selector one class heavier than Chatwoot's own
/// `!important` glyph rule, which loads after this one and otherwise wins on
/// order, leaving the glyph clipped in the corner (EG-834). Still always on
/// the page: it is a guest's way to support.
///
/// Here rather than in the web bridge so a test can read it.
const String supportBubblePhoneCss = '''
@media (max-width: 720px) {
  .woot-widget-bubble.woot-elements--right { bottom: 92px !important; right: 10px !important; width: 48px !important; height: 48px !important; }
  .woot-widget-bubble.woot-elements--right svg { width: 20px !important; height: 20px !important; margin: 14px !important; }
  .woot-widget-bubble.woot-elements--right.woot--close::before, .woot-widget-bubble.woot-elements--right.woot--close::after { left: 23px !important; top: 12px !important; height: 24px !important; }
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
