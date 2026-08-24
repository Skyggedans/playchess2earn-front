import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';

void main() {
  test('the inbox resolves to the literal path, not a game id', () {
    // `/:id` is the catch-all game route. A single-segment literal declared
    // after it silently becomes a game called "messages".
    expect(const MessagesRoute().location, '/messages');
  });

  test('a thread resolves to the path the server already composes', () {
    // NotificationLink builds exactly this for a DIRECT_MESSAGE, so the bell
    // deep-links into a thread with no client-side mapping at all.
    expect(const ConversationRoute(3).location, '/messages/3');
  });

  test('a signed-out visitor is sent to sign-in, carrying where they were '
      'going', () {
    expect(
      resolveRedirect(
        location: '/messages',
        isLoading: false,
        isSignedIn: false,
        needsOnboarding: false,
      ),
      '/signin?from=%2Fmessages',
    );

    // The thread too: there is no signed-out view of somebody's conversation.
    expect(
      resolveRedirect(
        location: '/messages/3',
        isLoading: false,
        isSignedIn: false,
        needsOnboarding: false,
      ),
      '/signin?from=%2Fmessages%2F3',
    );
  });

  test('a signed-in user stays where they are', () {
    expect(
      resolveRedirect(
        location: '/messages/3',
        isLoading: false,
        isSignedIn: true,
        needsOnboarding: false,
      ),
      isNull,
    );
  });
}
