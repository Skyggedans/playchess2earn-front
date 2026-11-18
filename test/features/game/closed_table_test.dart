import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

import 'support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().game;

/// A table the server closed while it waited (EG-780).
///
/// A board whose creator has had no live session for a minute leaves the
/// lobby. The creator who comes back to it used to find the same "waiting for
/// opponent" cover and a Cancel the server refuses: the snapshot still says
/// the game waits, and only its lobby record says the table is gone.
GameState _closedTable({bool isSpectator = false}) {
  final waiting = harnessGame(
    isRecordable: false,
    status: .waitingForOpponent,
    isSpectator: isSpectator,
    ownSide: isSpectator ? null : .white,
  );

  return waiting.copyWith(
    lobbyGame: waiting.lobbyGame!.copyWith(
      status: .canceled,
      blackPlayer: null,
    ),
  );
}

void main() {
  for (final width in [390.0, tabletWidth, 1400.0]) {
    testWidgets('at $width the creator back at a closed table is told it '
        'was closed because they were away, and offered no Cancel', (
      tester,
    ) async {
      await pumpGamePage(tester, width: width, state: _closedTable());

      expect(find.text(_t.boardClosed.awayTitle), findsOneWidget);
      expect(find.text(_t.boardClosed.awaySubtitle), findsOneWidget);
      expect(find.text(_t.boardWaiting.title), findsNothing);
      expect(find.text(_t.infoBar.cancel), findsNothing);
    });
  }

  testWidgets('a visitor at a closed table is told it is closed, not that '
      'they were away', (tester) async {
    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: _closedTable(isSpectator: true),
    );

    expect(find.text(_t.boardClosed.title), findsOneWidget);
    expect(find.text(_t.boardClosed.awayTitle), findsNothing);
    expect(find.text(_t.boardWaiting.title), findsNothing);
  });

  testWidgets('a table still open keeps the waiting cover and its Cancel', (
    tester,
  ) async {
    final waiting = harnessGame(
      isRecordable: false,
      status: .waitingForOpponent,
    );

    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: waiting.copyWith(
        lobbyGame: waiting.lobbyGame!.copyWith(blackPlayer: null),
      ),
    );

    expect(find.text(_t.boardWaiting.title), findsOneWidget);
    expect(find.text(_t.boardClosed.awayTitle), findsNothing);
    expect(find.text(_t.infoBar.cancel), findsWidgets);
  });
}
