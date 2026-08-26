/// The site that links handed to a human should point at.
///
/// On the web that is wherever the app is actually served from, so a staging
/// build hands out staging links rather than production ones. Off the web
/// `Uri.base` is a file path, so fall back to the canonical site.
///
/// Deliberately not a dart-define: on the web the browser already knows this,
/// and a build-time constant would be a second, staler source of truth.
String appOrigin() {
  final base = Uri.base;

  return base.scheme == 'http' || base.scheme == 'https' ? base.origin : _site;
}

/// The shareable URL of a game table.
///
/// The game id is already an eight-character base62 code and `/:id` is its
/// canonical route, so this *is* the short link — there is no code to mint and
/// nothing to resolve.
Uri gameInviteUri(String gameId) => Uri.parse('${appOrigin()}/$gameId');

/// The shareable URL of a tournament's private invite.
Uri tournamentInviteUri(String slug) => Uri.parse('${appOrigin()}/t/$slug');

const String _site = 'https://playchess2earn.com';
