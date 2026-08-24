import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';
import 'package:playchess2earn/src/features/messages/integration/widgets.dart';

/// Stubs only the repository boundary, so the real use case and the real
/// actions notifier both still run — a miswiring in either shows up in [opened]
/// just as surely as one in the widget.
class _RecordingMessagesRepository implements MessagesRepository {
  _RecordingMessagesRepository({this.failure});

  final Object? failure;
  final List<int> opened = [];

  @override
  Future<Conversation> openConversation({required int userId}) async {
    opened.add(userId);

    if (failure != null) throw failure!;

    return const Conversation(id: 3, roomKey: 'dm:7:9');
  }

  @override
  Future<List<ConversationSummary>> getConversations() async => const [];

  @override
  Future<int> getUnreadCount() async => 0;

  @override
  Future<void> markRead({required int conversationId}) async {}
}

Future<_RecordingMessagesRepository> _pump(
  WidgetTester tester, {
  Object? failure,
  required List<String> visited,
}) async {
  final repository = _RecordingMessagesRepository(failure: failure);

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) =>
            const Scaffold(body: Center(child: MessageButton(userId: 9))),
      ),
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
      overrides: [messagesRepositoryProvider.overrideWith((ref) => repository)],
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

  return repository;
}

void main() {
  testWidgets('pressing it opens the thread and goes there', (tester) async {
    final visited = <String>[];
    final repository = await _pump(tester, visited: visited);

    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();

    expect(repository.opened, [9]);
    expect(visited, ['/messages/3']);
  });

  // The refusal has to be seen. Navigating to a thread that was never opened
  // would land on an empty page and say nothing about why.
  testWidgets('a refused message says so and goes nowhere', (tester) async {
    final visited = <String>[];

    await _pump(
      tester,
      visited: visited,
      failure: const MessagesNotAllowedException(),
    );

    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();

    expect(visited, isEmpty);
    expect(
      find.text("This player doesn't accept messages from you."),
      findsOneWidget,
    );
  });

  testWidgets('any other failure says something rather than nothing', (
    tester,
  ) async {
    final visited = <String>[];

    await _pump(tester, visited: visited, failure: Exception('offline'));

    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();

    expect(visited, isEmpty);
    expect(find.text("Couldn't open that conversation"), findsOneWidget);
  });
}
