import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';

void main() {
  test('the route resolves to the literal path, not a game id', () {
    // `/:id` is the catch-all game route. A single-segment literal declared
    // after it silently becomes a game called "notifications" — the reason
    // /players, /watch and /puzzles all carry the same comment in routes.dart.
    expect(const NotificationsRoute().location, '/notifications');
  });

  test('a signed-out visitor is sent to sign-in, carrying where they were '
      'going', () {
    expect(
      resolveRedirect(
        location: '/notifications',
        isLoading: false,
        isSignedIn: false,
        needsOnboarding: false,
      ),
      '/signin?from=%2Fnotifications',
    );
  });

  test('a signed-in user stays on the page', () {
    expect(
      resolveRedirect(
        location: '/notifications',
        isLoading: false,
        isSignedIn: true,
        needsOnboarding: false,
      ),
      isNull,
    );
  });
}
