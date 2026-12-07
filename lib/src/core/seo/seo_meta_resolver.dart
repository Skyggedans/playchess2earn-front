import 'package:playchess2earn/src/core/seo/seo_meta.dart';

const _siteName = 'PlayInChess';
const _defaultOgImage = 'https://playinchess.com/og-image-v2.png';

const _homeTitle = 'PlayInChess — Play Live Chess for Stakes';
const _homeDescription =
    'Live video chess with real opponents — for money or for free. Fair-play '
    'checks, Glicko-2 ratings, tournaments and a global leaderboard.';

/// The tab title of every one-segment app screen that has no head of its own
/// below.
///
/// It is also the list that keeps a screen from being read as a game id: a
/// path missing here is `/abc123` to this resolver, which is how a newcomer on
/// `/onboarding` came to have a tab called "Live chess game" (EG-721). A route
/// added to `routes.dart` with a single segment belongs here.
const _screenTitles = {
  'onboarding': 'Get started',
  'play': 'Play',
  'puzzles': 'Puzzles',
  'messages': 'Messages',
  'notifications': 'Notifications',
  'referrals': 'Referrals',
  'signin': 'Sign in',
  'signup': 'Create your account',
  'forgot-password': 'Reset your password',
  'settings': 'Settings',
  'appeal': 'Appeal',
  'add-funds': 'Add funds',
  // The brand's own workspace. Never a game id, and never indexed.
  'brand': 'Brand workspace',
  '404': 'Page not found',
};

/// The public documents and policy pages, each with a head of its own: a
/// search result for one of them has to say what the page is (EG-831).
///
/// The backend's `SeoService` serves the same titles and descriptions to a
/// crawler; a change here is a change there.
const _contentPages = <String, ({String title, String description})>{
  'terms': (
    title: 'Terms of service — $_siteName',
    description:
        'The terms of service for playing chess for stakes on $_siteName: '
        'accounts, deposits and withdrawals, fair play, and what happens when '
        'the rules are broken.',
  ),
  'privacy': (
    title: 'Privacy policy — $_siteName',
    description:
        'How $_siteName collects, uses and protects your personal data — '
        'account details, verification documents, game records and video — '
        'and the rights you have over it.',
  ),
  'fair-play': (
    title: 'Fair play — $_siteName',
    description:
        'How $_siteName keeps money games fair: anti-cheat analysis of rated '
        'games, collusion checks between accounts, human review of flagged '
        'games and the right to appeal.',
  ),
  'eligible-jurisdictions': (
    title: 'Where you can play — $_siteName',
    description:
        'The countries and regions where you can play chess for stakes on '
        '$_siteName, where only free play is open, and where the platform is '
        'not available.',
  ),
  'promotions': (
    title: 'Promotions — $_siteName',
    description:
        'Live promotions on $_siteName: play rated games, earn pawns and push '
        'them in the Pawn Promotion draw for prizes, with the odds and recent '
        'winners published.',
  ),
};

/// One-segment paths that are never a game id but are either handled by a
/// branch of their own or only ever the first segment of a longer path.
const _reservedTopLevel = {
  'welcome',
  'watch',
  'players',
  'tournaments',
  'sponsors',
  'variants',
  'careers',
  'blog',
  'reset-password',
  'emailconfirm',
  'tournament',
  'sponsor',
  'wallet',
  'join',
  'admin',
  // The PlayInChess Board's Kickstarter pages (EG-875, EG-876).
  'kickstarter',
  // The `/t/{code}` invite link's first segment.
  't',
};

/// Maps a routed [uri] to the SEO metadata for that screen. Pure — the web head
/// writer (`applySeoMeta`) consumes the result. [origin]
/// (e.g. `https://playinchess.com`) builds the canonical URL when known;
/// without it the canonical is left null.
SeoMeta resolveSeoMeta(Uri uri, {String? origin}) {
  final path = uri.path.isEmpty ? '/' : uri.path;
  final segments = uri.pathSegments;
  final canonical = origin == null ? null : '$origin$path';

  if (path == '/') {
    return SeoMeta(
      title: _homeTitle,
      description: _homeDescription,
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/welcome') {
    return SeoMeta(
      title: 'PlayInChess — Chess played for real stakes',
      description:
          'Get matched by rating, play head-to-head for a stake you choose, and '
          'the winner takes the pot — settled in USDT or USDC. No house edge, '
          'fair-play monitored.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/watch') {
    return SeoMeta(
      title: 'Watch live chess games — $_siteName',
      description:
          'Spectate live money games on $_siteName board-first: real-stakes '
          'matches, ratings, clocks and prize pools, updated move by move.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  // A guest reads the puzzles showcase here rather than being bounced to
  // /signin (EG-881), so the page is indexable and says what it is. The head
  // matches the server's SSI branch for /puzzles word for word.
  if (path == '/puzzles') {
    return SeoMeta(
      title: 'Chess puzzles — $_siteName',
      description:
          'Solve chess puzzles on $_siteName: a free daily puzzle that keeps '
          'your streak and puzzle rating, plus duels, live races, rush and '
          'puzzle tournaments, with or without a stake.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/tournaments') {
    return SeoMeta(
      title: 'Chess tournaments for money — $_siteName',
      description:
          'Arena tournaments on $_siteName: continuous pairing, live '
          'standings and real prize pools. Join a scheduled event or run your '
          'own with a guaranteed prize fund.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/sponsors') {
    return SeoMeta(
      title: 'Sponsor a chess tournament — $_siteName',
      description:
          'Put your brand on a chess tournament: a branded header, a badge in '
          'the lobby and a page of your own. Prize contributions sit in escrow '
          'and unspent budget comes back.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/kickstarter') {
    // The share card's own image is still to come: [TBD] og-kickstarter.png.
    // Until then the site's card stands in, so a shared link never previews
    // a missing image.
    return SeoMeta(
      title: 'PlayInChess Board — Coming to Kickstarter',
      description:
          'A real chessboard that records every move and puts your '
          'over-the-board games on PlayInChess. Get notified at launch.',
      canonicalUrl: origin == null ? null : '$origin/kickstarter',
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/kickstarter/backers') {
    return SeoMeta(
      title: 'Backers of the PlayInChess Board — $_siteName',
      description:
          'The people who backed the PlayInChess Board on Kickstarter and '
          'chose to appear on the wall.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/kickstarter/creators') {
    return SeoMeta(
      title: 'Creator program — PlayInChess Board on Kickstarter',
      description:
          'Chess creators: help launch the PlayInChess Board, the smart '
          'chessboard that records your over-the-board games. Get personal '
          'links and share a creator pool if the campaign is funded.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/kickstarter/creators/terms') {
    return SeoMeta(
      title: 'Creator program terms — $_siteName',
      description:
          'The terms of the PlayInChess Board creator program: links, ad '
          'disclosure, how the creator pool is shared and paid.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/kickstarter/creators/me') {
    return SeoMeta(
      title: 'Creator dashboard — $_siteName',
      description: 'Your PlayInChess Board creator links and results.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (segments.length == 2 && segments.first == 'sponsor') {
    // The slug is all this resolver has — it is pure and never calls the
    // server. The authoritative head, with the brand's real name and its
    // JSON-LD, is the SSI fragment the backend renders for a crawler; this is
    // what a browser shows once Flutter has booted.
    final slug = segments[1];

    return SeoMeta(
      title: '${_titleise(slug)} — Chess sponsor — $_siteName',
      description:
          'Tournaments sponsored by ${_titleise(slug)} on $_siteName — prize '
          'pools, results and the brand behind them.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/variants') {
    return SeoMeta(
      title: 'Chess variants guide — $_siteName',
      description:
          'Every chess variant on $_siteName — Classic, Crazyhouse, Chess960, '
          'King of the Hill, Three-check, Atomic, Antichess, Horde and Racing '
          'Kings — with its starting position, its rules and its time '
          'controls.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/careers') {
    return SeoMeta(
      title: 'Careers — $_siteName',
      description:
          'Who builds $_siteName, how we work, and how to get in touch about '
          'working with us.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/contact') {
    return SeoMeta(
      title: 'Contact us — $_siteName',
      description:
          'How to reach $_siteName: the live chat on the site, our email '
          'address, and how brands get in touch about sponsorship.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (path == '/blog') {
    return SeoMeta(
      title: 'Blog — $_siteName',
      description:
          'News and notes from the team building $_siteName, the chess '
          'platform played for real stakes.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (segments.length == 2 && segments.first == 'blog') {
    // The slug is all a pure resolver has; the page itself carries the
    // post's real title.
    return SeoMeta(
      title: '${_titleise(segments[1])} — Blog — $_siteName',
      description: 'A post from the $_siteName blog.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
      ogType: 'article',
    );
  }

  if (path == '/players') {
    return SeoMeta(
      title: 'Players & Leaderboard — $_siteName',
      description:
          'Browse the $_siteName leaderboard: top-rated players by variant and '
          'speed, live presence and follower counts.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (segments.length == 2 && segments.first == 'tournament') {
    // The id is all a pure resolver has; the page names the event itself.
    return SeoMeta(
      title: 'Chess tournament — $_siteName',
      description:
          'Standings, pairings and the prize pool of this arena tournament on '
          '$_siteName.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
    );
  }

  if (segments.length == 1) {
    if (_contentPages[segments.first] case final page?) {
      return SeoMeta(
        title: page.title,
        description: page.description,
        canonicalUrl: canonical,
        ogImageUrl: _defaultOgImage,
      );
    }

    if (_screenTitles[segments.first] case final screen?) {
      return SeoMeta(
        title: '$screen — $_siteName',
        description: _homeDescription,
        canonicalUrl: canonical,
        ogImageUrl: _defaultOgImage,
      );
    }
  }

  final nickname = _profileNickname(segments);

  if (nickname != null) {
    return SeoMeta(
      title: '@$nickname — $_siteName',
      description:
          "View @$nickname's chess profile on $_siteName — rating, recent "
          'games and stats.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
      ogType: 'profile',
    );
  }

  if (_isGamePath(segments)) {
    return SeoMeta(
      title: 'Live chess game — $_siteName',
      description:
          'Watch this live chess game on $_siteName, with video, move list and '
          'evaluation.',
      canonicalUrl: canonical,
      ogImageUrl: _defaultOgImage,
      ogType: 'article',
    );
  }

  return SeoMeta(
    title: _siteName,
    description: _homeDescription,
    canonicalUrl: canonical,
    ogImageUrl: _defaultOgImage,
  );
}

/// The public nickname for a `/@nickname` route, or null when the path is not a
/// public profile (the own-profile alias `/@me` is private).
/// `nordwing-aviation` reads as `Nordwing Aviation` until the real name
/// arrives from the server.
String _titleise(String slug) => slug
    .split('-')
    .where((word) => word.isNotEmpty)
    .map((word) => word[0].toUpperCase() + word.substring(1))
    .join(' ');

String? _profileNickname(List<String> segments) {
  if (segments.isEmpty) return null;

  final first = segments.first;

  if (!first.startsWith('@')) return null;

  final nickname = first.substring(1);

  if (nickname.isEmpty || nickname == 'me') return null;

  return nickname;
}

bool _isGamePath(List<String> segments) {
  if (segments.length != 1) return false;

  final segment = segments.first;

  if (segment.startsWith('@')) return false;

  return !_reservedTopLevel.contains(segment) &&
      !_screenTitles.containsKey(segment);
}
