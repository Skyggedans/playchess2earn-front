// e2e-needs: sponsor missions
//
// The sponsor missions card, live, in the real web client signed in as white.
// White stands on the running arena's page, where the card has nothing to show
// yet. The test then plays the player's other half over HTTP: it takes today's
// free puzzle and solves it. With no reload and no navigation the card must
// follow the server's push: the streak mission reads 1/2 and the solve mission
// offers a Claim. White collects the reward: the row turns "✓ paid", the toast
// says +◎2 to your balance, the header's balance grows by the same ◎2, and the
// fund meter keeps its figure (a payout is paid from a promise already held).
// On the settled past event's page the sponsor card then carries the payout
// line, and the media-consent card takes an Allow for "Name in media".
//
// The brand is the back repo's scripts/e2e-sponsor.sh with the role `missions`:
// "Nordwing Puzzle Week", live, with a streak mission (2 days), a solve mission
// (◎2) and a finish mission on the past event, whose winner white is.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';

import '../support/fairplay.dart' show openPath;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart';
import '../support/waits.dart';

/// The header's balance pill as a number, or null while it is not on screen.
double? _pill(PatrolIntegrationTester $) {
  final figure = find.descendant(
    of: find.byType(BalancePill),
    matching: find.byType(Text),
  );

  if (figure.evaluate().isEmpty) return null;

  final text = $.tester.widget<Text>(figure.first).data ?? '';

  return double.tryParse(text.replaceAll(RegExp('[^0-9.]'), ''));
}

/// The text of the first [Text] under [key], or null while it is not on screen.
String? _textUnder(Key key) {
  final texts = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Text),
  );

  if (texts.evaluate().isEmpty) return null;

  return texts.evaluate().map((e) => (e.widget as Text).data ?? '').join(' | ');
}

/// White solves today's free puzzle over HTTP: the seed made exactly two fit
/// him, and the one the server serves is told by its position.
Future<void> _solveFreePuzzle() async {
  final session = (await whitePost('/puzzles/free'))! as Map<String, Object?>;
  final current = session['current']! as Map<String, Object?>;
  final fen = current['fen']! as String;

  final String uci;

  if (fen == sponsorPuzzleAFen) {
    uci = sponsorPuzzleAUci;
  } else if (fen == sponsorPuzzleBFen) {
    uci = sponsorPuzzleBUci;
  } else {
    fail('the served puzzle $fen is neither seeded one');
  }

  final answer =
      (await whitePost(
            '/puzzles/sessions/${session['id']}/move',
            body: {'ordinal': 0, 'ply': 0, 'uci': uci},
          ))!
          as Map<String, Object?>;

  expect(
    answer['solved'],
    isTrue,
    reason: 'the move $uci solves $fen: $answer',
  );
}

/// The mission ids of white's claims by template, once the server has made them.
Future<Map<String, int>> _missionIds() async {
  final claims = (await whiteGet('/missions'))! as List<Object?>;

  return {
    for (final claim in claims.cast<Map<String, Object?>>())
      claim['template']! as String: (claim['missionId']! as num).toInt(),
  };
}

void main() {
  patrolTest(
    'a puzzle solved elsewhere moves the missions card on its own, the Claim '
    'pays into the balance, and the settled event shows its payouts and asks '
    'for consent',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireSponsor();

      expect(
        [
          sponsorPuzzleAFen,
          sponsorPuzzleBFen,
          sponsorReward,
          sponsorFundLeft,
          sponsorFundTotal,
          sponsorPastPaid,
        ].every((v) => v.isNotEmpty),
        isTrue,
        reason:
            'pass the E2E_SPONSOR_* defines of the role `missions` '
            '(scripts/e2e-sponsor.sh missions prints them)',
      );

      final t = AppLocale.en.buildSync();
      final reward = double.parse(sponsorReward);

      await runRealApp($, () async {
        await signInAsWhite($);

        // The sign-in returns before the login settles, and its redirect
        // would overwrite an address opened right after it.
        await $(E2eKeys.navTournaments).waitUntilExists();

        // The rail is a column that does not scroll: with the missions card,
        // the sponsor card and the consent card above it, a 900 px window
        // leaves the chat 11 px and the consent button off the screen.
        await $.platform.web.resizeWindow(size: const Size(1440, 1600));
        await $.pump(const Duration(milliseconds: 300));

        logStep('standing on the running arena, $sponsorLive');
        await openPath($, '/tournament/$sponsorLiveId');
        await $(sponsorLive).waitUntilExists();
        await waitUntil(
          $,
          () => _pill($) != null,
          () => 'the balance pill to show',
        );

        final before = _pill($)!;

        logStep('solving the free puzzle over HTTP, the page stays as it is');
        await _solveFreePuzzle();

        final ids = await _missionIds();
        final streak = ids['PUZZLE_STREAK'];
        final solve = ids['SOLVE_PUZZLE'];

        expect(streak, isNotNull, reason: 'a streak claim exists: $ids');
        expect(solve, isNotNull, reason: 'a solve claim exists: $ids');

        logStep('waiting for the card to follow the push, without a reload');
        await $(E2eKeys.missionClaim(solve!)).waitUntilExists();
        await $(E2eKeys.missionProgress(streak!)).waitUntilExists();
        await $(
          E2eKeys.missionRow(streak),
        ).$(t.sponsor.missions.progress(done: 1, total: 2)).waitUntilExists();

        logStep('the claim is the only way the solve mission pays');
        await tapOnScreen($, $(E2eKeys.missionClaim(solve)));

        await $(E2eKeys.missionPaid(solve)).waitUntilExists();
        await $(
          t.sponsor.missions.toastCash(amount: sponsorReward),
        ).waitUntilExists();

        logStep('the balance in the header grew by ◎$sponsorReward');
        await waitUntil(
          $,
          () => ((_pill($) ?? -1) - (before + reward)).abs() < 0.005,
          () => 'the pill to show ${before + reward} (it shows ${_pill($)})',
        );

        logStep('the fund meter reads $sponsorFundLeft of $sponsorFundTotal');
        await showOnScreen($, $(E2eKeys.missionFundMeter));
        await waitUntil(
          $,
          () => (_textUnder(E2eKeys.missionFundMeter) ?? '').contains(
            t.sponsor.missions.fundLeft(
              left: sponsorFundLeft,
              total: sponsorFundTotal,
            ),
          ),
          () =>
              'the meter to read $sponsorFundLeft of $sponsorFundTotal '
              '(it reads ${_textUnder(E2eKeys.missionFundMeter)})',
        );

        logStep('on the settled event, $sponsorPast');
        await openPath($, '/tournament/$sponsorPastId');
        await showOnScreen($, $(E2eKeys.tournamentSponsorPayouts));
        await waitUntil(
          $,
          () => RegExp(
            '◎$sponsorPastPaid(\\.00)?(?![0-9])',
          ).hasMatch(_textUnder(E2eKeys.tournamentSponsorPayouts) ?? ''),
          () =>
              'the payout line to carry ◎$sponsorPastPaid (it reads '
              '${_textUnder(E2eKeys.tournamentSponsorPayouts)})',
        );

        logStep('white may allow the brand to name him in media');
        await showOnScreen($, $(E2eKeys.mediaConsentCard));
        await tapOnScreen($, $(E2eKeys.mediaConsentAllow('NAME_IN_MEDIA')));
        await $(
          E2eKeys.mediaConsentWithdraw('NAME_IN_MEDIA'),
        ).waitUntilExists();
        await waitUntil(
          $,
          () => (_textUnder(E2eKeys.mediaConsentCard) ?? '').contains(
            RegExp(r'Allowed \S'),
          ),
          () =>
              'the consent card to say Allowed (it reads '
              '${_textUnder(E2eKeys.mediaConsentCard)})',
        );

        logStep('the other offer is still open');
        await $(E2eKeys.mediaConsentAllow('WINNER_BADGE')).waitUntilExists();
      });
    },
  );
}
