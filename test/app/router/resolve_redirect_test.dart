import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';

void main() {
  group('resolveRedirect', () {
    test('a signed-out guest on the lobby stays put', () {
      // The lobby is the front door for everybody. A guest sent from it to the
      // landing could never reach it at all — not even through the logo, which
      // points at `/` and so bounced straight back.
      expect(
        resolveRedirect(
          location: '/',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    test('a signed-in user on the promo landing stays put', () {
      // The landing is the "about the project" page now, linked from the menu
      // and the footer — a member following that link must get to read it.
      expect(
        resolveRedirect(
          location: '/welcome',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    test('a signed-in user on the lobby stays put', () {
      expect(
        resolveRedirect(
          location: '/',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    test('a signed-out guest on the promo landing stays put', () {
      expect(
        resolveRedirect(
          location: '/welcome',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    test('the Watch hub is public — no redirect either way', () {
      expect(
        resolveRedirect(
          location: '/watch',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        isNull,
      );
      expect(
        resolveRedirect(
          location: '/watch',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    test('a still-resolving session never redirects (cold start / crawl)', () {
      for (final location in ['/', '/welcome', '/@me', '/settings']) {
        expect(
          resolveRedirect(
            location: location,
            isLoading: true,
            isSignedIn: false,
            needsOnboarding: false,
          ),
          isNull,
          reason: 'loading at $location',
        );
      }
    });

    test('a protected route still bounces a guest to sign-in', () {
      expect(
        resolveRedirect(
          location: '/@me',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        '/signin?from=%2F%40me',
      );
      expect(
        resolveRedirect(
          location: '/settings',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        '/signin?from=%2Fsettings',
      );
    });

    test('the sign-in return address keeps the query of the page asked for', () {
      // `/brand?package=series` is the package chosen on /sponsors. The guard
      // decides on the path, but the address it remembers must be the whole of
      // what was asked for, or the choice is lost on the way through sign-in.
      expect(
        resolveRedirect(
          location: '/brand',
          uri: '/brand?package=series',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        '/signin?from=%2Fbrand%3Fpackage%3Dseries',
      );
    });

    test('the query never decides whether a page needs a session', () {
      expect(
        resolveRedirect(
          location: '/watch',
          uri: '/watch?package=series',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    test('the brand workspace bounces a guest to sign-in and back', () {
      expect(
        resolveRedirect(
          location: '/brand',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        '/signin?from=%2Fbrand',
      );
      expect(
        resolveRedirect(
          location: '/brand',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    test('a signed-in user on a protected route stays put', () {
      expect(
        resolveRedirect(
          location: '/@me',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    group('onboarding gate', () {
      test('a signed-in user who needs onboarding is funneled to it', () {
        expect(
          resolveRedirect(
            location: '/',
            isLoading: false,
            isSignedIn: true,
            needsOnboarding: true,
          ),
          '/onboarding',
        );
      });

      test('the onboarding gate cannot be deep-linked past', () {
        expect(
          resolveRedirect(
            location: '/@me',
            isLoading: false,
            isSignedIn: true,
            needsOnboarding: true,
          ),
          '/onboarding',
        );
      });

      test('a user who needs onboarding stays on the wizard', () {
        expect(
          resolveRedirect(
            location: '/onboarding',
            isLoading: false,
            isSignedIn: true,
            needsOnboarding: true,
          ),
          isNull,
        );
      });

      test('a finished user is bounced off the wizard to the lobby', () {
        expect(
          resolveRedirect(
            location: '/onboarding',
            isLoading: false,
            isSignedIn: true,
            needsOnboarding: false,
          ),
          '/',
        );
      });

      test('the gate never interrupts the e-mail-confirm flow', () {
        expect(
          resolveRedirect(
            location: '/emailconfirm/abc',
            isLoading: false,
            isSignedIn: true,
            needsOnboarding: true,
          ),
          isNull,
        );
      });

      test('a guest is never sent to onboarding — sign-in instead', () {
        expect(
          resolveRedirect(
            location: '/onboarding',
            isLoading: false,
            isSignedIn: false,
            needsOnboarding: false,
          ),
          '/signin?from=%2Fonboarding',
        );
      });
    });
  });

  group('the retired Balance tab (EG-813)', () {
    test('/@me/balance forwards to the Wallet tab it was merged into', () {
      expect(
        resolveRedirect(
          location: '/@me/balance',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        '/@me/wallet',
      );
    });

    test('the forward keeps the query the link carried', () {
      expect(
        resolveRedirect(
          location: '/@me/balance',
          uri: '/@me/balance?from=push',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        '/@me/wallet?from=push',
      );
    });

    test('a guest is forwarded first and then caught by the wallet gate', () {
      expect(
        resolveRedirect(
          location: '/@me/balance',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        '/@me/wallet',
      );
    });

    test('an own profile reached by nickname is forwarded the same way', () {
      expect(
        resolveRedirect(
          location: '/@zoe/balance',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        '/@zoe/wallet',
      );
    });

    test('the Wallet tab itself stays where it is', () {
      expect(
        resolveRedirect(
          location: '/@me/wallet',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        isNull,
      );
    });
  });

  /// Inside the Telegram Mini App the product is free play only (EG-849):
  /// Telegram sells digital goods for Stars alone, so no page that moves money
  /// is reachable there, and the server refuses a Telegram account's stakes
  /// and deposits in any case.
  group('resolveRedirect inside Telegram', () {
    for (final location in [
      '/wallet/deposit',
      '/wallet/withdraw',
      '/wallet/history',
      '/@me/wallet',
      '/@me/balance',
      '/settings/verification',
      '/promotions',
      '/promotions/42',
      '/brand',
      '/sponsors',
      '/sponsor/acme',
    ]) {
      test('$location sends the player to the lobby', () {
        expect(
          resolveRedirect(
            location: location,
            isLoading: false,
            isSignedIn: true,
            needsOnboarding: false,
            isTelegramMiniApp: true,
          ),
          '/',
        );
      });
    }

    test('the same money page outside Telegram is left alone', () {
      expect(
        resolveRedirect(
          location: '/wallet/deposit',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
        ),
        isNull,
      );
    });

    test('a free page inside Telegram is left alone', () {
      expect(
        resolveRedirect(
          location: '/play',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: false,
          isTelegramMiniApp: true,
        ),
        isNull,
      );
    });

    test('a new Telegram account is not funnelled through onboarding', () {
      // The account is named after the Telegram username already, and the
      // wizard's money step has nothing to offer here: opening the app should
      // reach a board.
      expect(
        resolveRedirect(
          location: '/',
          isLoading: false,
          isSignedIn: true,
          needsOnboarding: true,
          isTelegramMiniApp: true,
        ),
        isNull,
      );
    });
  });
}
