/// The screen a notification's server-composed link leads to, named for the
/// row's "opens · …" line (mockup `.nf-dest`).
///
/// Read off the path rather than the type: the server owns the type → route
/// table (`NotificationLink.kt`), and a row whose link fell back to the lobby
/// must say "Lobby", not the screen its type would normally open.
enum NotificationDestination {
  lobby,
  game,
  tournament,
  wallet,
  withdrawal,
  tribunal,
  appeal,
  profile,
  settings,
  brand,
  messages;

  /// The first path segments that are routes of their own, so a one-segment
  /// path that is none of them is the board route `/:id`.
  static const _namedRoots = {
    'appeal',
    'brand',
    'messages',
    'notifications',
    'onboarding',
    'play',
    'players',
    'puzzles',
    'referrals',
    'settings',
    'signin',
    'signup',
    'sponsors',
    'tournaments',
    'watch',
    'welcome',
  };

  /// Null for no link, a link off the app, or a path no row is known to carry.
  static NotificationDestination? fromLink(String? link) {
    if (link == null || !link.startsWith('/')) return null;

    final segments = Uri.parse(
      link,
    ).pathSegments.where((segment) => segment.isNotEmpty).toList();

    if (segments.isEmpty) return .lobby;

    final [root, ...rest] = segments;

    return switch (root) {
      // `balance` is the tab merged into the Wallet tab (EG-813); a link
      // composed before that still forwards there.
      '@me'
          when rest.firstOrNull == 'wallet' || rest.firstOrNull == 'balance' =>
        .wallet,
      '@me' when rest.firstOrNull == 'tribunal' => .tribunal,
      _ when root.startsWith('@') => .profile,
      'tournament' || 'tournaments' => .tournament,
      'wallet' when rest.firstOrNull == 'withdraw' => .withdrawal,
      'wallet' => .wallet,
      'appeal' => .appeal,
      'settings' => .settings,
      'brand' => .brand,
      'messages' => .messages,
      _ when rest.isEmpty && !_namedRoots.contains(root) => .game,
      _ => null,
    };
  }
}
