// e2e-needs: black first-game
//
// The game screen at a tablet's width (EG-565), in the real web client signed
// in as white: the opponent sits above the board and the user below it, as the
// board is oriented (EG-799; the info bar seated them side by side before);
// the move history is folded into one row that Expand opens and Collapse folds
// again; the resignation comes from the folded row's phase button; and once
// the result card is closed the post-game card offers a rematch under the
// result, which a tablet used to have no way to do.
//
// The opponent is e2e/black.js in the back repo with E2E_SCENARIO=first-game.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/board.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart' show whiteNickname;
import '../support/viewport.dart';
import '../support/waits.dart';

const _afterE4E5 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR';
const _afterNf3Nc6 = 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R';
const _afterBc4Nf6 = 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R';

double _seatY(PatrolIntegrationTester $, String nickname) =>
    $.tester.getCenter($(E2eKeys.gameSeat(nickname)).first).dy;

void main() {
  patrolTest(
    'plays a game at a tablet\'s width: seats, folded moves, rematch in reach',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();

      if (whiteNickname.isEmpty) {
        fail('E2E_WHITE_NICKNAME is not set — run through tool/e2e_web.sh');
      }

      final t = AppLocale.en.buildSync();

      await runRealApp($, () async {
        // Signed in at the default window: the sign-in page is not what this
        // file is about, and its button sits under the fold of a short one.
        await signInAsWhite($);
        await useTabletWindow($);
        await joinBlacksGame($);

        logStep('playing e2e4');
        await playMove($, 'e2', 'e4');
        await waitForPlacement($, _afterE4E5);

        logStep('the opponent sits above the board, the user below it');
        // Exists, not visible: a plate's centre can fall on the empty end of
        // its name column, which takes no hits — only its place matters here.
        // Auto seats a tablet's players around the board (EG-799).
        await $(E2eKeys.gameSeat(blackNickname)).waitUntilExists();
        expect(
          _seatY($, blackNickname),
          lessThan(_seatY($, whiteNickname)),
          reason: 'black ($blackNickname) is the opponent and sits above',
        );

        logStep('the recording chip says Off');
        expect(
          $(E2eKeys.gameRecChip).$(t.recording.videoPanel.off),
          findsOneWidget,
        );

        logStep('the moves are folded into one row; expanding and folding');
        await $(E2eKeys.gameMovesExpand).waitUntilVisible();
        expect($('e4'), findsWidgets);
        await tapInView($, $(E2eKeys.gameMovesExpand));
        await $(E2eKeys.gameMovesCollapse).waitUntilVisible();
        await tapInView($, $(E2eKeys.gameMovesCollapse));
        await $(E2eKeys.gameMovesExpand).waitUntilVisible();

        logStep('playing g1f3 and f1c4');
        await playMove($, 'g1', 'f3');
        await waitForPlacement($, _afterNf3Nc6);
        await playMove($, 'f1', 'c4');
        await waitForPlacement($, _afterBc4Nf6);

        logStep('resigning from the folded row');
        await tapInView($, $(E2eKeys.gameResign));
        await $(E2eKeys.gameResignConfirm).tap();
        await waitForResult($, t.game.result.youLost, score: '0 – 1');

        logStep('closing the card: the info bar offers a rematch');
        await $(E2eKeys.gameResult).$(t.game.result.analyze).tap();
        await waitForResultToGo($);
        await $(E2eKeys.gameBarRematch).waitUntilVisible();
      });
    },
  );
}
