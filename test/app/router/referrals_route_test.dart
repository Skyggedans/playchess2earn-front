import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';

void main() {
  test('the route resolves to the literal path, not a game id', () {
    // `/:id` is the catch-all game route. A single-segment literal declared
    // after it silently becomes a game called "referrals".
    expect(const ReferralsRoute().location, '/referrals');
  });

  test('it lands on the profile tab that owns the invite programme', () {
    expect(ReferralsRoute.destination, '/@me/referrals');
  });

  test('the destination is the one that carries the auth gate', () {
    // /referrals itself is public — it only exists to forward. The gate lives
    // on /@me/**, so a signed-out visitor is caught one hop later and returned
    // to the tab, not to the forwarder.
    expect(
      resolveRedirect(
        location: '/referrals',
        isLoading: false,
        isSignedIn: false,
        needsOnboarding: false,
      ),
      isNull,
    );

    expect(
      resolveRedirect(
        location: '/@me/referrals',
        isLoading: false,
        isSignedIn: false,
        needsOnboarding: false,
      ),
      '/signin?from=%2F%40me%2Freferrals',
    );
  });

  test('a signed-in user is forwarded and stays there', () {
    expect(
      resolveRedirect(
        location: '/@me/referrals',
        isLoading: false,
        isSignedIn: true,
        needsOnboarding: false,
      ),
      isNull,
    );
  });
}
