import 'dart:async';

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
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';
import 'package:playchess2earn/src/features/messages/integration/pages.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 7, email: 'me@test', nickname: 'me');
const _other = User(id: 9, email: 'w@test', nickname: 'winged004');
const _conversationId = 3;

class _RecordingMessagesRepository implements MessagesRepository {
  var readCalls = 0;

  @override
  Future<void> markRead({required int conversationId}) async {
    readCalls += 1;
  }

  @override
  Future<List<ConversationSummary>> getConversations() async => const [];

  @override
  Future<int> getUnreadCount() async => 0;

  @override
  Future<Conversation> openConversation({required int userId}) =>
      throw UnimplementedError();
}

/// The room, driven by the test instead of by STOMP.
class _StubChatController extends ChatController {
  _StubChatController(this._stream);

  final Stream<IList<ChatMessage>> _stream;

  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) => _stream;
}

ChatMessage _message({required String id, required User from}) => ChatMessage(
  type: .private,
  id: id,
  content: 'hello',
  fromUser: from,
  createdAt: DateTime.utc(2026, 8, 25),
);

Future<_RecordingMessagesRepository> _pump(
  WidgetTester tester, {
  required Stream<IList<ChatMessage>> messages,
  List<ConversationSummary>? conversations,
}) async {
  await tester.binding.setSurfaceSize(const Size(700, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final repository = _RecordingMessagesRepository();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _viewer),
        messagesRepositoryProvider.overrideWith((ref) => repository),
        conversationsProvider.overrideWith(
          (ref) async =>
              conversations ??
              const [
                ConversationSummary(
                  id: _conversationId,
                  otherUser: _other,
                  unreadCount: 0,
                ),
              ],
        ),
        chatControllerProvider(
          ChatRoom.direct(_conversationId, _viewer.id),
        ).overrideWith(() => _StubChatController(messages)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: ConversationPage(conversationId: _conversationId),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repository;
}

void main() {
  // The thread used to be the timeline and nothing else: a conversation opened
  // from a profile and not yet written in showed "No messages yet" over an
  // empty screen, with no way to tell who it was with.
  testWidgets('an empty thread still names who it is with', (tester) async {
    await _pump(tester, messages: Stream.value(const IListConst([])));

    expect(find.text('winged004'), findsOneWidget);
  });

  testWidgets('a thread the inbox does not carry falls back to a placeholder', (
    tester,
  ) async {
    // A deep link from the bell into a thread past the server's hundred-row
    // inbox window. The header has to degrade, not throw.
    await _pump(
      tester,
      messages: Stream.value(const IListConst([])),
      conversations: const [],
    );

    expect(find.text('—'), findsOneWidget);
    expect(find.text('winged004'), findsNothing);
  });

  // markRead used to fire once on mount, so a message arriving while you were
  // reading stayed unread and its bell row was never deleted.
  testWidgets('a message arriving while the thread is open marks it read '
      'again', (tester) async {
    final room = StreamController<IList<ChatMessage>>();

    addTearDown(() {
      if (room.hasListener) room.close();
    });

    // An empty room first: a timeline still loading spins forever and
    // `pumpAndSettle` never returns.
    room.add(const IListConst([]));

    final repository = await _pump(tester, messages: room.stream);

    final onMount = repository.readCalls;

    room.add(IList([_message(id: 'm1', from: _other)]));
    await tester.pumpAndSettle();

    expect(repository.readCalls, onMount + 1);
  });

  testWidgets('the viewer\'s own message does not mark anything read', (
    tester,
  ) async {
    // Otherwise every line you send is a write nobody asked for, and the
    // server publishes a read event for a thread whose state did not change.
    final room = StreamController<IList<ChatMessage>>();

    addTearDown(() {
      if (room.hasListener) room.close();
    });

    // An empty room first: a timeline still loading spins forever and
    // `pumpAndSettle` never returns.
    room.add(const IListConst([]));

    final repository = await _pump(tester, messages: room.stream);

    final onMount = repository.readCalls;

    room.add(IList([_message(id: 'm1', from: _viewer)]));
    await tester.pumpAndSettle();

    expect(repository.readCalls, onMount);
  });
}
