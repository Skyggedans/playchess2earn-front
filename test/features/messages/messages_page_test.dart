import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/integration/pages.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

ConversationSummary _row({
  int id = 3,
  String nickname = 'winged004',
  int unread = 0,
  DateTime? at,
  String? preview,
}) => ConversationSummary(
  id: id,
  otherUser: User(id: 9, email: 'w@test', nickname: nickname),
  lastMessageAt: at,
  lastMessagePreview: preview,
  unreadCount: unread,
);

Future<void> _pump(
  WidgetTester tester, {
  required List<ConversationSummary> conversations,
  Object? failure,
  required List<String> visited,
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const MessagesPage()),
      GoRoute(
        path: '/messages/:id',
        builder: (context, state) {
          visited.add(state.uri.path);

          return const Scaffold(body: Text('thread'));
        },
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        conversationsProvider.overrideWith((ref) async {
          if (failure != null) throw failure;

          return conversations;
        }),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an empty inbox says how to start one', (tester) async {
    await _pump(tester, conversations: const [], visited: []);

    expect(find.text('No conversations yet'), findsOneWidget);
    expect(
      find.text('Open a player\'s profile and press Message to start one.'),
      findsOneWidget,
    );
  });

  testWidgets('a row shows the preview and opens the thread', (tester) async {
    final visited = <String>[];

    await _pump(
      tester,
      conversations: [
        _row(at: DateTime(2026, 8, 20), preview: 'see you at the board'),
      ],
      visited: visited,
    );

    expect(find.text('winged004'), findsOneWidget);
    expect(find.text('see you at the board'), findsOneWidget);

    await tester.tap(find.text('winged004'));
    await tester.pumpAndSettle();

    expect(visited, ['/messages/3']);
  });

  // A thread opened from a profile and never written in is a real state, and an
  // empty line where the preview goes reads as a bug.
  testWidgets('a thread with nothing in it says so', (tester) async {
    await _pump(tester, conversations: [_row()], visited: []);

    expect(find.text('No messages yet'), findsOneWidget);
  });

  testWidgets('unread rows carry their count', (tester) async {
    await _pump(
      tester,
      conversations: [_row(unread: 4, preview: 'four of these')],
      visited: [],
    );

    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('a failed load says so rather than looking empty', (
    tester,
  ) async {
    await _pump(
      tester,
      conversations: const [],
      failure: Exception('offline'),
      visited: [],
    );

    expect(find.text("Couldn't load your messages"), findsOneWidget);
    expect(find.text('No conversations yet'), findsNothing);
  });
}
