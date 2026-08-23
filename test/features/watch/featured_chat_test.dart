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
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/featured_chat.dart';

const _gameId = 'g1';

final _room = ChatRoom.spectators(_gameId);

/// The spectators' room without a socket behind it.
class _StubChatController extends ChatController {
  _StubChatController(this._messages);

  final IList<ChatMessage> _messages;

  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) => Stream.value(_messages);
}

Future<void> _pump(WidgetTester tester, {User? user}) async {
  final messages = IList([
    ChatMessage(
      type: .spectator,
      id: 'm1',
      content: 'great knight sac here',
      createdAt: DateTime(2026, 8, 23, 21, 15),
      fromUser: const User(id: 7, nickname: 'rook_lift'),
    ),
  ]);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        chatControllerProvider(
          _room,
        ).overrideWith(() => _StubChatController(messages)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: FeaturedChat(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a guest reads the room but is told to sign in to post', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Live chat'), findsOneWidget);
    expect(find.text('great knight sac here'), findsOneWidget);
    expect(find.text('Sign in to join the conversation'), findsOneWidget);
    expect(find.byType(ChatInput), findsNothing);
  });

  testWidgets('a signed-in watcher gets the input', (tester) async {
    await _pump(tester, user: const User(id: 3, nickname: 'zugzwang_zoe'));

    expect(find.text('great knight sac here'), findsOneWidget);
    expect(find.text('Sign in to join the conversation'), findsNothing);
    expect(find.byType(ChatInput), findsOneWidget);
  });
}
