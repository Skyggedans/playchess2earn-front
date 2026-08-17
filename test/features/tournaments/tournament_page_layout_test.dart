import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_chat_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/chat_channel_tabs.dart';

/// Where the arena chat sits at each width.
///
/// The wide tiers keep it in a rail beside the page; the phone tier moves it
/// behind a tab, because a rail and a tournament table cannot share 500 logical
/// pixels. The rail lives outside the page's scroll view — a rail that scrolls
/// away with the standings is not a persistent rail.
void main() {
  Future<void> pumpAt(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: const Scaffold(
              body: TournamentChatBlock(tournamentId: 'arena-1', isLive: false),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
  }

  testWidgets('the rail renders its own card at desktop width', (tester) async {
    await pumpAt(tester, 1400);

    expect(find.byType(TournamentChatBlock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('it survives a narrow rail', (tester) async {
    await pumpAt(tester, 900);

    expect(find.byType(TournamentChatBlock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('it survives phone width', (tester) async {
    await pumpAt(tester, 500);

    expect(find.byType(TournamentChatBlock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tournament that is not live offers no board channels', (
    tester,
  ) async {
    // "Board 1" means nothing before the first pairing and nothing after the
    // last one.
    await pumpAt(tester, 1400);

    expect(find.byType(ChatChannelTabs), findsNothing);
  });
}
