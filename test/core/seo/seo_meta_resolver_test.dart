import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/seo/seo_meta_resolver.dart';

void main() {
  const origin = 'https://playinchess.com';

  group('resolveSeoMeta', () {
    test(
      'every head points at the PlayInChess card and no play-to-earn pitch',
      () {
        // EG-847: the card the server renders, so the head the app writes
        // during navigation agrees with it.
        for (final path in ['/', '/watch', '/players', '/terms', '/abc123']) {
          final meta = resolveSeoMeta(Uri.parse(path), origin: origin);

          expect(meta.ogImageUrl, '$origin/og-image-v2.png', reason: path);
          expect(
            meta.description.toLowerCase(),
            isNot(contains('play-to-earn')),
            reason: path,
          );
        }

        expect(
          resolveSeoMeta(Uri.parse('/'), origin: origin).description,
          contains('for money or for free'),
        );
      },
    );

    test('home carries the marketing title and root canonical', () {
      final meta = resolveSeoMeta(Uri.parse('/'), origin: origin);

      expect(meta.title, contains('PlayInChess'));
      expect(meta.description, isNotEmpty);
      expect(meta.canonicalUrl, 'https://playinchess.com/');
    });

    test('the promo landing carries the stakes marketing meta', () {
      final meta = resolveSeoMeta(Uri.parse('/welcome'), origin: origin);

      expect(meta.title, contains('real stakes'));
      expect(meta.description, isNotEmpty);
      expect(meta.canonicalUrl, 'https://playinchess.com/welcome');
    });

    test('the Watch hub resolves to a spectating title, not a game', () {
      final meta = resolveSeoMeta(Uri.parse('/watch'), origin: origin);

      expect(meta.title.toLowerCase(), contains('watch'));
      expect(meta.title.toLowerCase(), isNot(contains('this live chess game')));
      expect(meta.canonicalUrl, 'https://playinchess.com/watch');
    });

    test('the puzzles showcase is advertised, agreeing with the server', () {
      // EG-881: a guest now reads a showcase at /puzzles instead of being
      // bounced to /signin, so the page is indexable and its head says what
      // the server's SSI head says.
      final meta = resolveSeoMeta(Uri.parse('/puzzles'), origin: origin);

      expect(meta.title, 'Chess puzzles — PlayInChess');
      expect(meta.description, contains('free daily puzzle'));
      expect(meta.canonicalUrl, 'https://playinchess.com/puzzles');
      expect(meta.ogType, 'website');
    });

    test('players resolves to the leaderboard', () {
      final meta = resolveSeoMeta(Uri.parse('/players'), origin: origin);

      expect(meta.title.toLowerCase(), contains('leaderboard'));
      expect(meta.canonicalUrl, 'https://playinchess.com/players');
    });

    test('public profile carries the nickname and profile og:type', () {
      final meta = resolveSeoMeta(Uri.parse('/@magnus'), origin: origin);

      expect(meta.title, contains('magnus'));
      expect(meta.canonicalUrl, 'https://playinchess.com/@magnus');
      expect(meta.ogType, 'profile');
    });

    test('profile tab still resolves to the profile', () {
      final meta = resolveSeoMeta(Uri.parse('/@magnus/games'), origin: origin);

      expect(meta.title, contains('magnus'));
      expect(meta.ogType, 'profile');
    });

    test('own profile /@me is not a public profile', () {
      final meta = resolveSeoMeta(Uri.parse('/@me'), origin: origin);

      expect(meta.title, isNot(contains('@me')));
      expect(meta.ogType, 'website');
    });

    test('a single-segment id resolves to a game', () {
      final meta = resolveSeoMeta(Uri.parse('/abc123'), origin: origin);

      expect(meta.title.toLowerCase(), contains('game'));
      expect(meta.canonicalUrl, 'https://playinchess.com/abc123');
    });

    test('a link to one round of a series is still the game page', () {
      // `?round=n` opens the analysis on a round (EG-490); the page, and the
      // one canonical address it is indexed under, are the game's.
      final meta = resolveSeoMeta(Uri.parse('/abc123?round=2'), origin: origin);

      expect(meta.title.toLowerCase(), contains('game'));
      expect(meta.ogType, 'article');
      expect(meta.canonicalUrl, 'https://playinchess.com/abc123');
    });

    test('a reserved screen is not treated as a game', () {
      final meta = resolveSeoMeta(Uri.parse('/settings'), origin: origin);

      expect(meta.ogType, 'website');
      expect(meta.title.toLowerCase(), isNot(contains('game')));
    });

    test('canonical is null without an origin', () {
      final meta = resolveSeoMeta(Uri.parse('/@magnus'));

      expect(meta.canonicalUrl, isNull);
    });
  });

  // Every one-segment path that is not a known screen was taken for a game id,
  // so a newcomer on /onboarding had a tab called "Live chess game" (EG-721).
  test('an app screen is never titled as a live game', () {
    const screens = {
      '/onboarding': 'Get started — PlayInChess',
      '/play': 'Play — PlayInChess',
      '/messages': 'Messages — PlayInChess',
      '/referrals': 'Referrals — PlayInChess',
      '/notifications': 'Notifications — PlayInChess',
      '/settings': 'Settings — PlayInChess',
      '/signin': 'Sign in — PlayInChess',
      '/signup': 'Create your account — PlayInChess',
      '/appeal': 'Appeal — PlayInChess',
      '/fair-play': 'Fair play — PlayInChess',
      '/eligible-jurisdictions': 'Where you can play — PlayInChess',
      '/promotions': 'Promotions — PlayInChess',
    };

    for (final MapEntry(key: path, value: title) in screens.entries) {
      expect(resolveSeoMeta(Uri.parse(path)).title, title, reason: path);
    }
  });

  test('a tournament page is titled as a tournament', () {
    expect(
      resolveSeoMeta(Uri.parse('/tournament/42')).title,
      'Chess tournament — PlayInChess',
    );
  });

  test(
    'the variants guide, careers, contact and the blog carry heads of their own',
    () {
      final pages = {
        '/variants': 'variants',
        '/careers': 'careers',
        '/contact': 'contact',
        '/blog': 'blog',
      };

      for (final MapEntry(key: path, value: word) in pages.entries) {
        final meta = resolveSeoMeta(Uri.parse(path), origin: origin);

        expect(meta.title.toLowerCase(), contains(word), reason: path);
        expect(meta.title, isNot(contains('Live chess game')), reason: path);
        expect(meta.description, isNotEmpty, reason: path);
        expect(meta.canonicalUrl, '$origin$path', reason: path);
      }
    },
  );

  // The documents and policy pages were read as the site default or, for
  // /terms and /privacy, as a live game (EG-831): a search result for any of
  // them said nothing about what the page is.
  test('the policy and promotions pages carry heads of their own', () {
    const pages = {
      '/terms': 'Terms of service — PlayInChess',
      '/privacy': 'Privacy policy — PlayInChess',
      '/fair-play': 'Fair play — PlayInChess',
      '/eligible-jurisdictions': 'Where you can play — PlayInChess',
      '/promotions': 'Promotions — PlayInChess',
    };

    final home = resolveSeoMeta(Uri.parse('/')).description;

    for (final MapEntry(key: path, value: title) in pages.entries) {
      final meta = resolveSeoMeta(Uri.parse(path), origin: origin);

      expect(meta.title, title, reason: path);
      expect(meta.description, isNot(home), reason: path);
      expect(meta.canonicalUrl, '$origin$path', reason: path);
    }
  });

  test('a blog post is an article titled by its slug', () {
    final meta = resolveSeoMeta(
      Uri.parse('/blog/how-playinchess-was-built'),
      origin: origin,
    );

    expect(meta.title, contains('How Playinchess Was Built'));
    expect(meta.title, contains('Blog'));
    expect(meta.ogType, 'article');
    expect(
      meta.canonicalUrl,
      'https://playinchess.com/blog/how-playinchess-was-built',
    );
  });

  test('a one-segment path that is no screen is still a game', () {
    expect(
      resolveSeoMeta(Uri.parse('/a1b2c3')).title,
      'Live chess game — PlayInChess',
    );
  });
}
