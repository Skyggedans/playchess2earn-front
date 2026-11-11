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
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_timeline.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/blocks.dart';

class _Room extends ChatController {
  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) => Stream.value(
    [
      const ChatMessage(
        type: .tournament,
        id: 'm-1',
        content: 'good game',
        fromUser: User(id: 2, email: '', nickname: 'friendly'),
      ),
      const ChatMessage(
        type: .tournament,
        id: 'm-2',
        content: 'you are terrible',
        fromUser: User(id: 3, email: '', nickname: 'troll'),
      ),
    ].lock,
  );
}

/// EG-734: blocking somebody did nothing to the rooms everybody shares, so
/// the player you blocked went on talking at you in the arena chat.
void main() {
  testWidgets('a blocked player\'s messages are not drawn for the blocker', (
    tester,
  ) async {
    final room = ChatRoom.tournament('arena-1');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatControllerProvider(room).overrideWith(_Room.new),
          currentUserProvider.overrideWith((ref) async => null),
          blockedUserIdsProvider.overrideWithValue({3}),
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

    expect(find.text('good game'), findsOneWidget);
    expect(find.text('you are terrible'), findsNothing);
    expect(find.text('troll'), findsNothing);
  });
}
