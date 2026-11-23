import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_empty_state.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The wide table used to render a bare header when it had no rows — the empty
/// state existed only in the narrow card layout, and neither told the viewer
/// whether the lobby was empty or their own filter was.
Future<void> _pump(
  WidgetTester tester, {
  required VoidCallback? onClear,
}) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: LobbyTable(
              rows: const [],
              now: DateTime(2026, 8, 23, 12),
              flashedId: null,
              onJoin: (_) {},
              onBoost: (_) {},
              boostingId: null,
              onClearFilter: onClear,
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  final board = t.lobby.board;

  testWidgets('an empty waiting list says so, and offers no filter reset', (
    tester,
  ) async {
    await _pump(tester, onClear: null);

    expect(find.text(board.noGames), findsOneWidget);
    expect(find.text(board.noMatch), findsNothing);
    expect(find.text(board.clearFilter), findsNothing);
  });

  testWidgets('an empty lobby is marked with a pawn, not an hourglass', (
    tester,
  ) async {
    // `design/home-lobby.jsx:215` draws `.le-art ♟`. An hourglass says "wait
    // for something to happen"; the state exists to say the opposite — post a
    // game and be first in line.
    await _pump(tester, onClear: null);

    expect(find.byType(PieceMark), findsOneWidget);
    expect(find.byIcon(Icons.hourglass_empty_rounded), findsNothing);
  });

  testWidgets('a filter that hides every row keeps its own mark', (
    tester,
  ) async {
    // The filter state is the viewer's own doing, and its icon says which
    // control to reach for; the pawn belongs to the other message.
    await _pump(tester, onClear: () {});

    expect(find.byIcon(Icons.filter_alt_off_outlined), findsOneWidget);
    expect(find.byType(PieceMark), findsNothing);
  });

  testWidgets('a filter that hides every row is named as such and reversible', (
    tester,
  ) async {
    var didClear = false;

    await _pump(tester, onClear: () => didClear = true);

    expect(find.text(board.noMatch), findsOneWidget);
    expect(find.text(board.noGames), findsNothing);

    await tester.tap(find.text(board.clearFilter));
    await tester.pump();

    expect(didClear, isTrue);
  });

  // EG-733: "No one is waiting" read as "nobody is here". People are — they
  // just have not posted a game — and saying how many makes posting one worth
  // the click.
  group('the people online, under an empty lobby', () {
    Future<void> pumpEmpty(WidgetTester tester, {int? online}) =>
        tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: darkTheme,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: AppLocaleUtils.supportedLocales,
              home: Scaffold(
                body: LobbyEmptyState(onClearFilter: null, onlineCount: online),
              ),
            ),
          ),
        );

    testWidgets('are counted when there is somebody besides the viewer', (
      tester,
    ) async {
      await pumpEmpty(tester, online: 12);

      expect(find.text('12 PLAYERS ONLINE RIGHT NOW'), findsOneWidget);
    });

    // EG-802: the count leaves the viewer out on the server now, so one is
    // somebody else, and the strip above says the same number.
    testWidgets('count a single other player, since the viewer is not in it', (
      tester,
    ) async {
      await pumpEmpty(tester, online: 1);

      expect(find.text('1 PLAYER ONLINE RIGHT NOW'), findsOneWidget);
    });

    testWidgets('are not mentioned when nobody else is here', (tester) async {
      await pumpEmpty(tester, online: 0);

      expect(find.textContaining('ONLINE'), findsNothing);

      await pumpEmpty(tester);

      expect(find.textContaining('ONLINE'), findsNothing);
    });
  });

  // EG-772: `design/home-lobby.jsx:216-217`. The mockup's hint points "on the
  // left", ours pointed "above"; the form is beside the lobby on a desktop and
  // over it on a phone, so neither is true at every width and the sentence
  // points nowhere.
  testWidgets('the empty waiting list speaks the mockup and points nowhere', (
    tester,
  ) async {
    await _pump(tester, onClear: null);

    expect(board.noGames, 'Ready to make your move and win money?');
    expect(board.noGamesHint, startsWith('No open games yet.'));
    expect(board.noGamesHint, contains('the moment it’s live'));
    expect(find.text(board.noGames), findsOneWidget);
    expect(find.text(board.noGamesHint), findsOneWidget);

    for (final direction in ['above', 'below', 'left', 'right', 'beside']) {
      expect(board.noGamesHint, isNot(contains(direction)), reason: direction);
    }
  });
}
