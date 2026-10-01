import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/chat/application/chat_error_provider.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_conversation.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _line = 'the line the Tribunal judged';

/// An arena whose history is one line from white, recording what is posted.
class _Arena implements ChatRepository {
  final sent = <(String, String?)>[];

  @override
  void send(String content, {String? replyToId}) =>
      sent.add((content, replyToId));

  @override
  Future<IList<ChatMessage>> fetchHistory() async => [
    ChatMessage(
      type: .tournament,
      id: 'm-1',
      content: _line,
      fromUser: const User(id: 1, nickname: 'white'),
      createdAt: DateTime.utc(2026, 10, 1, 12),
    ),
  ].lock;

  @override
  Future<IList<ChatMessage>> fetchOlderThan(DateTime before) async =>
      const IListConst([]);

  @override
  Stream<IList<ChatMessage>> watchMessages() =>
      const Stream<IList<ChatMessage>>.empty();
}

/// A reply to a line the Tribunal hid is refused, and the sender is told why.
///
/// The line stays on the screens of everybody who saw it before the verdict
/// (EG-214 sends no tombstone), so answering it is an ordinary click. The
/// server refuses it to the sender alone (EG-497); without its own copy the
/// composer would swallow the refusal, and the reply would simply vanish.
void main() {
  testWidgets(
    'a refused reply to a hidden line says why, and drops the quote',
    (tester) async {
      const room = ChatRoom.tournament('arena-1');
      final arena = _Arena();
      final refusals = StreamController<StompException>.broadcast();

      addTearDown(refusals.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            chatRepositoryProvider(room).overrideWithValue(arena),
            chatErrorsProvider.overrideWith((ref) => refusals.stream),
            currentUserProvider.overrideWith(
              (ref) async => const User(id: 2, nickname: 'black'),
            ),
          ],
          child: TranslationProvider(
            child: MaterialApp(
              theme: darkTheme,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: AppLocaleUtils.supportedLocales,
              home: const Scaffold(
                body: SizedBox(
                  height: 600,
                  child: ChatConversation(room: room, isFilling: true),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Reply sits under the line and shows on hover.
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);

      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text(_line)));
      await tester.pump();
      await tester.tap(find.text('Reply'));
      await tester.pump();

      expect(find.text('Replying to white'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'agreed');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pump();

      expect(arena.sent, [('agreed', 'm-1')]);

      // The server's answer, on the sender's private error topic.
      refusals.add(
        StompException(
          StompErrorCode.fromCode('CHAT_REPLY_UNAVAILABLE'),
          'The message you are replying to is no longer available',
        ),
      );
      await tester.pump();

      expect(
        find.text('You can no longer reply to that message'),
        findsOneWidget,
      );
      // The quote does not linger to be sent again.
      expect(find.text('Replying to white'), findsNothing);

      // Like every refusal, it fades on its own.
      await tester.pump(const Duration(seconds: 4));

      expect(
        find.text('You can no longer reply to that message'),
        findsNothing,
      );
    },
  );
}
