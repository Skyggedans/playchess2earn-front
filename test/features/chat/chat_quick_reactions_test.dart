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
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_conversation.dart';

const _reactions = ['Good luck', 'Have fun', 'Nice move', 'gg'];

/// An empty room that remembers what was posted into it.
class _EmptyRoomController extends ChatController {
  _EmptyRoomController(this._sent);

  final List<String> _sent;

  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) =>
      Stream.value(const IListConst([]));

  @override
  void send(String text, {String? replyToId}) => _sent.add(text);
}

Future<List<String>> _pump(
  WidgetTester tester,
  ChatRoom room, {
  String? disabledHint,
}) async {
  final sent = <String>[];

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        chatControllerProvider(
          room,
        ).overrideWith(() => _EmptyRoomController(sent)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChatConversation(room: room, disabledHint: disabledHint),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return sent;
}

void main() {
  // The empty players' room offers the mockup's one-tap openers, so wishing
  // the opponent a good game is a tap rather than typing on a phone (EG-749).
  testWidgets('an empty game chat offers the quick reactions', (tester) async {
    await _pump(tester, const ChatRoom.game('g-1'));

    for (final reaction in _reactions) {
      expect(find.widgetWithText(ActionChip, reaction), findsOneWidget);
    }
  });

  testWidgets('a quick reaction posts its words into the room', (tester) async {
    final sent = await _pump(tester, const ChatRoom.game('g-1'));

    await tester.tap(find.widgetWithText(ActionChip, 'Nice move'));
    await tester.pump();

    expect(sent, ['Nice move']);
  });

  testWidgets('a room nobody may post in offers no reactions', (tester) async {
    await _pump(
      tester,
      const ChatRoom.game('g-1'),
      disabledHint: 'Chat opens once your opponent arrives',
    );

    expect(find.byType(ActionChip), findsNothing);
  });

  testWidgets('the spectators, the arena and a direct thread get none', (
    tester,
  ) async {
    for (final room in [
      const ChatRoom.spectators('g-1'),
      const ChatRoom.tournament('t-1'),
      const ChatRoom.direct(1, 2),
    ]) {
      await _pump(tester, room);

      expect(find.byType(ActionChip), findsNothing, reason: '$room');
    }
  });
}
