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

const _waitingLine = 'Waiting for an opponent to join…';

/// The players' room as the server leaves it once the game has begun: the
/// line it wrote while the board was open is still the first thing in it.
class _StaleWaitingController extends ChatController {
  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) => Stream.value(
    [
      const ChatMessage(
        type: .system,
        id: 's-1',
        systemCode: 'waitingForOpponent',
        content: _waitingLine,
      ),
      const ChatMessage(type: .private, id: 'm-1', content: 'good luck'),
    ].lock,
  );
}

Future<void> _pump(WidgetTester tester, {required Set<String> hidden}) async {
  final room = ChatRoom.game('g-1');

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        chatControllerProvider(room).overrideWith(_StaleWaitingController.new),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChatConversation(room: room, hiddenSystemCodes: hidden),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  // Two people a dozen moves into a game read "Waiting for an opponent to
  // join…" above their own messages, because the line the server posted into
  // the room while the board was open is never taken back (EG-721).
  testWidgets('a system line the host has outlived is not drawn', (
    tester,
  ) async {
    await _pump(tester, hidden: {'waitingForOpponent'});

    expect(find.text(_waitingLine), findsNothing);
    expect(find.text('good luck'), findsOneWidget);
  });

  testWidgets('the same line still shows while it is true', (tester) async {
    await _pump(tester, hidden: const {});

    expect(find.text(_waitingLine), findsOneWidget);
  });
}
