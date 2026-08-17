import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_conversation.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_timeline.dart';

/// The one seam where the refactor could silently change the game page.
///
/// `ChatConversation` has two layout modes: a card that sizes to its content
/// inside a scrolling page, and a rail that fills a height it was given. Get it
/// backwards and either the timeline is a sliver in a tall rail, or an
/// `Expanded` lands inside an unbounded parent and throws.
void main() {
  Widget host({required Widget child, required bool isBounded}) {
    return ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: isBounded
                ? SizedBox(height: 600, child: child)
                : SingleChildScrollView(child: child),
          ),
        ),
      ),
    );
  }

  testWidgets('the in-game card sizes to its content inside a scroll view', (
    tester,
  ) async {
    // The game page's shape: an unbounded parent, so the timeline must keep its
    // own height cap and must not be wrapped in an Expanded.
    await tester.pumpWidget(
      host(
        isBounded: false,
        child: const ChatConversation(room: ChatRoom.game('g-1')),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(ChatTimeline), findsOneWidget);

    // Capped at the card's 220px. An unbounded timeline here would either throw
    // or grow the page without limit.
    expect(
      tester.getSize(find.byType(ChatTimeline)).height,
      lessThanOrEqualTo(220),
    );
  });

  testWidgets('the arena rail fills the height it is given', (tester) async {
    await tester.pumpWidget(
      host(
        isBounded: true,
        child: const ChatConversation(
          room: ChatRoom.tournament('arena-1'),
          isFilling: true,
        ),
      ),
    );

    expect(tester.takeException(), isNull);

    // Materially taller than the card's 220px cap — the rail is using its box.
    expect(tester.getSize(find.byType(ChatTimeline)).height, greaterThan(300));
  });

  testWidgets('a filling conversation still renders its disabled note', (
    tester,
  ) async {
    // The signed-out and muted cases both replace the input; the rail must not
    // lose that just because it lays out differently.
    await tester.pumpWidget(
      host(
        isBounded: true,
        child: const ChatConversation(
          room: ChatRoom.tournament('arena-1'),
          isFilling: true,
          disabledHint: 'Sign in to join the conversation',
        ),
      ),
    );

    expect(find.text('Sign in to join the conversation'), findsOneWidget);
  });
}
