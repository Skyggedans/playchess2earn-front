import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_conversation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/chat_mute.dart';

/// A muted person must be told, not merely refused.
///
/// The server rejects the post either way; without the note the composer just
/// swallows what they typed, which reads as a broken chat rather than a
/// sanction they can appeal.
void main() {
  Widget host(String? disabledHint) => ProviderScope(
    child: TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: ChatConversation(
              room: const ChatRoom.tournament('arena-1'),
              isFilling: true,
              disabledHint: disabledHint,
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('a mute replaces the composer with the reason', (tester) async {
    await tester.pumpWidget(host('You are muted until 2026-08-24 12:00:00'));

    expect(
      find.text('You are muted until 2026-08-24 12:00:00'),
      findsOneWidget,
    );
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('without a mute the composer is there', (tester) async {
    await tester.pumpWidget(host(null));

    expect(find.byType(TextFormField), findsOneWidget);
  });

  group('the mute entity', () {
    test('a null term is permanent', () {
      // Which is why the copy branches: "muted until null" is not a sentence.
      final mute = ChatMute(reason: 'Chat abuse', mutedAt: DateTime(2026, 8));

      expect(mute.until, isNull);
    });

    test('a term survives the mapping', () {
      final mute = ChatMute(
        reason: 'Chat abuse',
        mutedAt: DateTime(2026, 8, 17),
        until: DateTime(2026, 8, 24),
        caseId: 5,
      );

      expect(mute.until, DateTime(2026, 8, 24));
      expect(mute.caseId, 5);
    });
  });
}
