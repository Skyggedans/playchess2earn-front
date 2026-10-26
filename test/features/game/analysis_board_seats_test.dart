import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart'
    show GameAnalysisFeed;
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/game/application/game_layout_controller.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_page_harness.dart';

/// A device that sits the players around the board.
class _Split extends GameLayoutController {
  @override
  CompactGameLayout build() => .split;
}

/// No engine analysis: the panels wait, and nothing polls.
class _NoAnalysisYet extends GameAnalysisFeed {
  @override
  Stream<GameAnalysis> build(String gameId, int round) => const Stream.empty();
}

/// A finished series of two rounds. The viewer is [harnessBlack] — black in
/// round 2, which is the one the game state carries, and white in round 1,
/// because the rematch swapped the colours (EG-501).
GameState _series() =>
    harnessGame(
      isRecordable: false,
      status: .resigned,
      ownSide: .black,
    ).copyWith(
      currentRoundNumber: 2,
      winnerSide: .white,
      // Told apart by their clocks: the strip under the board must be the side at
      // the bottom of the board, and those are different sides per round.
      whitePlayerTime: const Duration(minutes: 5),
      blackPlayerTime: const Duration(minutes: 3),
    );

final _rounds = [
  GameRound(
    number: 1,
    status: .resigned,
    winnerSide: .white,
    whitePlayerNickname: harnessBlack.nickname,
    blackPlayerNickname: harnessWhite.nickname,
  ),
  GameRound(
    number: 2,
    status: .resigned,
    winnerSide: .white,
    whitePlayerNickname: harnessWhite.nickname,
    blackPlayerNickname: harnessBlack.nickname,
  ),
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the strip under the board is the side at the bottom of it', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: _series(),
      rounds: _rounds,
      overrides: [
        gameLayoutControllerProvider.overrideWith(_Split.new),
        for (final round in _rounds)
          gameAnalysisFeedProvider(
            harnessGameId,
            round.number,
          ).overrideWith(_NoAnalysisYet.new),
      ],
    );
    await tester.pump();

    Finder strips() => find.byType(BoardPlayerStrip);

    Finder underTheBoard() =>
        tester.getCenter(strips().at(0)).dy >
            tester.getCenter(strips().at(1)).dy
        ? strips().at(0)
        : strips().at(1);

    Finder acrossTheBoard() =>
        tester.getCenter(strips().at(0)).dy >
            tester.getCenter(strips().at(1)).dy
        ? strips().at(1)
        : strips().at(0);

    void expectUnderTheBoard({required bool won}) {
      // Whichever round is on the board, the viewer is the one under it, and
      // the plate is that round's seat: the winner's mark belongs to whoever
      // won the round being reviewed, on the side it was won from.
      expect(
        find.descendant(
          of: underTheBoard(),
          matching: find.text(harnessBlack.nickname),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: underTheBoard(), matching: find.text('WINNER')),
        won ? findsOneWidget : findsNothing,
      );
      expect(
        find.descendant(of: acrossTheBoard(), matching: find.text('WINNER')),
        won ? findsNothing : findsOneWidget,
      );
    }

    // Round 2, the one the game state carries: the viewer had black and lost
    // it, so the winner's mark is across the board.
    expectUnderTheBoard(won: false);

    ProviderScope.containerOf(
      tester.element(find.byType(GamePage)),
    ).read(analysisCursorProvider(harnessGameId).notifier).selectRound(1);
    await tester.pump();

    // Round 1: the viewer had white and won it, and the analysis board turns
    // to white — so the strip under the board is white's, which is theirs,
    // not the live round's black (EG-569).
    expectUnderTheBoard(won: true);
  });
}
