import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_page_harness.dart';

/// Turning the board on a phone (EG-568).
///
/// The only flip control used to be the move card's navigation row, and the
/// phone tier never mounts that card: it has the move bar instead. A spectator
/// on a phone, and a player reviewing a finished game, had no way to turn the
/// board at all — so the control sits in the compact bar, which is on screen
/// in every phase and for everyone.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> expectFlips(
    WidgetTester tester,
    GameState state, {
    bool closeTheResult = false,
  }) async {
    await pumpGamePage(tester, width: 390, state: state);

    if (closeTheResult) {
      // The result card covers the page until it is closed, which is what a
      // player does before they look back over the game.
      ProviderScope.containerOf(
        tester.element(find.byType(GamePage)),
      ).read(resultPopupDismissedProvider(harnessGameId).notifier).dismiss();
      await tester.pump(const Duration(milliseconds: 16));
    }

    double seatOf(String nickname) =>
        tester.getCenter(find.byKey(E2eKeys.gameSeat(nickname))).dy;

    final before =
        seatOf(harnessWhite.nickname) - seatOf(harnessBlack.nickname);

    await tester.tap(find.byKey(E2eKeys.gameFlipBoard));
    await tester.pump();

    final after = seatOf(harnessWhite.nickname) - seatOf(harnessBlack.nickname);

    expect(before.sign, -after.sign, reason: 'the seats did not change places');
    expect(tester.takeException(), isNull);
  }

  testWidgets('a phone turns the board during play', (tester) async {
    await expectFlips(tester, harnessGame(isRecordable: false));
  });

  testWidgets('a phone turns the board while the game is being reviewed', (
    tester,
  ) async {
    // The move bar, which carries the "…" menu, is gone by now.
    await expectFlips(
      tester,
      harnessGame(isRecordable: false, status: .resigned),
      closeTheResult: true,
    );
  });

  testWidgets('a spectator on a phone turns the board too', (tester) async {
    await expectFlips(
      tester,
      harnessGame(isRecordable: false, isSpectator: true, ownSide: null),
    );
  });
}
