import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_timeline.dart';

ChatMessage _message(String id, DateTime at) =>
    ChatMessage(type: .private, id: id, content: id, createdAt: at);

final _newest = [
  _message('c', DateTime.utc(2026, 8, 25, 12)),
  _message('d', DateTime.utc(2026, 8, 25, 13)),
].lock;

final _older = [
  _message('a', DateTime.utc(2026, 8, 25, 10)),
  _message('b', DateTime.utc(2026, 8, 25, 11)),
].lock;

/// Records the cursor it was asked for, and answers one page of older messages
/// exactly once — a second ask is the end of the thread.
class _PagedChatRepository implements ChatRepository {
  _PagedChatRepository({this.older = const IListConst([])});

  final IList<ChatMessage> older;
  final cursors = <DateTime>[];

  @override
  Future<IList<ChatMessage>> fetchOlderThan(DateTime before) async {
    cursors.add(before);

    return cursors.length == 1 ? older : const IListConst([]);
  }

  @override
  Future<IList<ChatMessage>> fetchHistory() async => _newest;

  @override
  Stream<IList<ChatMessage>> watchMessages() =>
      const Stream<IList<ChatMessage>>.empty();

  @override
  void send(String content, {String? replyToId}) {}
}

ProviderContainer _container(ChatRoom room, _PagedChatRepository repository) {
  final container = ProviderContainer(
    overrides: [chatRepositoryProvider(room).overrideWithValue(repository)],
  );

  addTearDown(container.dispose);

  // The controller is autoDispose: without a standing listener it is torn down
  // the moment `read` returns.
  container.listen(chatControllerProvider(room), (_, _) {});

  return container;
}

/// The room, with a fixed set of messages and no socket behind it.
class _StubChatController extends ChatController {
  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) => Stream.value(_newest);
}

Future<void> _pumpTimeline(WidgetTester tester, ChatRoom room) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chatControllerProvider(room).overrideWith(_StubChatController.new),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(height: 600, child: ChatTimeline(room: room)),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  final room = ChatRoom.direct(3, 7);

  // The cursor was implemented end to end — the endpoint, the query parameter,
  // the two-branch server query — and then never passed, so a thread was
  // permanently capped at the newest page.
  test(
    'the older page is asked for from the oldest message on screen',
    () async {
      final repository = _PagedChatRepository(older: _older);
      final container = _container(room, repository);

      await container.read(chatControllerProvider(room).future);

      await container.read(chatControllerProvider(room).notifier).loadOlder();

      expect(repository.cursors, [DateTime.utc(2026, 8, 25, 12)]);
    },
  );

  test('older messages land above what was already there', () async {
    final container = _container(room, _PagedChatRepository(older: _older));

    await container.read(chatControllerProvider(room).future);

    await container.read(chatControllerProvider(room).notifier).loadOlder();

    final messages = container.read(chatControllerProvider(room)).value!;

    expect(messages.map((message) => message.id), ['a', 'b', 'c', 'd']);
  });

  test(
    'the end of the thread answers false, so the affordance can retire',
    () async {
      final container = _container(room, _PagedChatRepository(older: _older));

      await container.read(chatControllerProvider(room).future);

      final notifier = container.read(chatControllerProvider(room).notifier);

      expect(await notifier.loadOlder(), isTrue);
      expect(await notifier.loadOlder(), isFalse);
    },
  );

  test('a page already on screen is not shown twice', () async {
    // The cursor is exclusive, but two messages sharing a millisecond would
    // otherwise arrive on both sides of it.
    final container = _container(
      room,
      _PagedChatRepository(older: _older.add(_newest.first)),
    );

    await container.read(chatControllerProvider(room).future);

    await container.read(chatControllerProvider(room).notifier).loadOlder();

    final messages = container.read(chatControllerProvider(room)).value!;

    expect(messages.map((message) => message.id), ['a', 'b', 'c', 'd']);
  });

  testWidgets('a direct thread offers the way back through it', (tester) async {
    await _pumpTimeline(tester, ChatRoom.direct(3, 7));

    expect(find.text('Load older messages'), findsOneWidget);
  });

  testWidgets('a public room does not — there is no cursor behind it', (
    tester,
  ) async {
    // A spectator or arena room is a fixed newest-N snapshot, so the button
    // could only ever come back empty.
    await _pumpTimeline(tester, const ChatRoom.spectators('g-1'));

    expect(find.text('Load older messages'), findsNothing);
  });
}
