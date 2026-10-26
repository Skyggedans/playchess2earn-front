import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/seo/seo_meta_resolver.dart';

void main() {
  const origin = 'https://playchess2earn.com';

  group('resolveSeoMeta', () {
    test('home carries the marketing title and root canonical', () {
      final meta = resolveSeoMeta(Uri.parse('/'), origin: origin);

      expect(meta.title, contains('PlayChess2Earn'));
      expect(meta.description, isNotEmpty);
      expect(meta.canonicalUrl, 'https://playchess2earn.com/');
    });

    test('the promo landing carries the stakes marketing meta', () {
      final meta = resolveSeoMeta(Uri.parse('/welcome'), origin: origin);

      expect(meta.title, contains('real stakes'));
      expect(meta.description, isNotEmpty);
      expect(meta.canonicalUrl, 'https://playchess2earn.com/welcome');
    });

    test('the Watch hub resolves to a spectating title, not a game', () {
      final meta = resolveSeoMeta(Uri.parse('/watch'), origin: origin);

      expect(meta.title.toLowerCase(), contains('watch'));
      expect(meta.title.toLowerCase(), isNot(contains('this live chess game')));
      expect(meta.canonicalUrl, 'https://playchess2earn.com/watch');
    });

    test('the puzzle hub is not advertised, because it is behind sign-in', () {
      // `_requiresAuth` bounces a signed-out visitor to /signin and the SSI
      // fragment answers `noindex`; a full marketing head here only
      // disagreed with that, and a JS-executing crawler saw both (EG-325).
      final meta = resolveSeoMeta(Uri.parse('/puzzles'), origin: origin);

      expect(meta.title.toLowerCase(), isNot(contains('puzzles for money')));
      expect(meta.ogType, 'website');
    });

    test('players resolves to the leaderboard', () {
      final meta = resolveSeoMeta(Uri.parse('/players'), origin: origin);

      expect(meta.title.toLowerCase(), contains('leaderboard'));
      expect(meta.canonicalUrl, 'https://playchess2earn.com/players');
    });

    test('public profile carries the nickname and profile og:type', () {
      final meta = resolveSeoMeta(Uri.parse('/@magnus'), origin: origin);

      expect(meta.title, contains('magnus'));
      expect(meta.canonicalUrl, 'https://playchess2earn.com/@magnus');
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
      expect(meta.canonicalUrl, 'https://playchess2earn.com/abc123');
    });

    test('a link to one round of a series is still the game page', () {
      // `?round=n` opens the analysis on a round (EG-490); the page, and the
      // one canonical address it is indexed under, are the game's.
      final meta = resolveSeoMeta(Uri.parse('/abc123?round=2'), origin: origin);

      expect(meta.title.toLowerCase(), contains('game'));
      expect(meta.ogType, 'article');
      expect(meta.canonicalUrl, 'https://playchess2earn.com/abc123');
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
}
