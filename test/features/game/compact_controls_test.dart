import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';
import 'package:playchess2earn/src/features/responsible/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import 'support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().game;

class _RecordingCommands extends Fake implements GameCommandRepository {
  int offerRematchCalls = 0;

  @override
  void offerRematch({int? round}) => offerRematchCalls++;
}

void main() {
  testWidgets('a phone keeps the move bar while the table is open', (
    tester,
  ) async {
    // The bar was removed until the first move, so the column had nothing
    // telling the player why the board was quiet.
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false, status: .waitingForOpponent),
    );

    expect(find.byType(MoveBarBlock), findsOneWidget);
    expect(find.text(_t.gameHistory.noMovesYetWaiting), findsOneWidget);
  });

  testWidgets('a phone plays from the phase button and the menu', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false),
    );

    final controls = tester.widget<GameControls>(find.byType(GameControls));

    expect(controls.style, GameControlsStyle.menu);
    expect(find.byKey(E2eKeys.gameMoreMenu), findsOneWidget);
  });

  testWidgets('the narrowest phone fits the move bar with its controls', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: 320,
      state: harnessGame(isRecordable: false),
    );

    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, tabletWidth]) {
    testWidgets('a player at $width can offer a rematch after the game', (
      tester,
    ) async {
      // Once the result card was closed, the only Rematch left was on the
      // wide bar — out of reach on every compact tier.
      final commands = _RecordingCommands();

      await pumpGamePage(
        tester,
        width: width,
        state: harnessGame(isRecordable: false, status: .resigned),
        overrides: [
          gameCommandsUseCaseProvider(harnessGameId).overrideWith(
            (ref) => GameCommandsUseCase(gameCommandRepository: commands),
          ),
          walletBalanceProvider.overrideWith(
            (ref) async => WalletBalance(
              availableUsd: 1000,
              pendingUsd: 0,
              currency: 'USD',
            ),
          ),
          isMoneyPlayBlockedProvider.overrideWithValue(false),
        ],
      );

      // The result card covers the page until the player closes it.
      ProviderScope.containerOf(
        tester.element(find.byType(GamePage)),
      ).read(resultPopupDismissedProvider(harnessGameId).notifier).dismiss();
      await tester.pump(const Duration(milliseconds: 16));

      await tester.ensureVisible(find.byKey(E2eKeys.gameBarRematch));
      await tester.tap(find.byKey(E2eKeys.gameBarRematch));

      expect(commands.offerRematchCalls, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a spectator has no rematch to offer', (tester) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(
        isRecordable: false,
        status: .resigned,
        isSpectator: true,
        ownSide: null,
      ),
    );

    expect(find.byKey(E2eKeys.gameBarRematch), findsNothing);
  });

  testWidgets('a phone says when nobody records the game', (tester) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false),
    );

    expect(
      find.descendant(
        of: find.byKey(E2eKeys.gameRecChip),
        matching: find.text(AppLocale.en.buildSync().recording.videoPanel.off),
      ),
      findsOneWidget,
    );
  });
}
