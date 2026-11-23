import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/support_bubble_observer.dart';

import '../../support/fake_support_chat.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
    GoRoute(path: '/:id', builder: (_, _) => const SizedBox.shrink()),
    GoRoute(path: '/@me/:tab', builder: (_, _) => const SizedBox.shrink()),
  ],
);

void main() {
  testWidgets('shows the chat button in the lobby and hides it in a game', (
    tester,
  ) async {
    final chat = FakeSupportChat();
    final router = _router();

    addTearDown(router.dispose);
    addTearDown(attachSupportBubbleUpdates(router, chat.setBubbleVisible));

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(chat.bubble.last, isTrue);

    router.go('/9je9uqI5');
    await tester.pumpAndSettle();

    expect(chat.bubble.last, isFalse);

    router.go('/');
    await tester.pumpAndSettle();

    expect(chat.bubble.last, isTrue);
  });

  testWidgets('of the profile tabs, only the wallet carries the button', (
    tester,
  ) async {
    final chat = FakeSupportChat();
    final router = _router();

    addTearDown(router.dispose);
    addTearDown(attachSupportBubbleUpdates(router, chat.setBubbleVisible));

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go('/@me/games');
    await tester.pumpAndSettle();

    expect(chat.bubble.last, isFalse);

    router.go('/@me/wallet');
    await tester.pumpAndSettle();

    expect(chat.bubble.last, isTrue);
  });
}
