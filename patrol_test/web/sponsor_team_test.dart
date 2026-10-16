// e2e-needs: sponsor owner
//
// A brand's team and its books, in the real web client signed in as white —
// this time the Owner of the brand. White hands the budget to himself, drops
// black (who held it) to an Analyst, removes him, and adds him back by typing
// his nickname and picking the suggestion, as a Manager. The statement then
// shows the launch hold black paid, and the brand's draft quiz campaign says
// why it cannot launch yet (read first, while black still holds the funded
// budget).
//
// The brand is the back repo's scripts/e2e-sponsor.sh with the role `owner`:
// white is the Owner, black holds the budget and paid ◎110 for launching
// "Nordwing Autumn Cup", and "Nordwing Quiz Drive" is a draft whose quiz waits
// for the platform's review.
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

/// Every [Text] under [key], joined, or null while [key] is not on screen.
String? _textUnder(Key key) {
  final texts = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Text),
  );

  if (texts.evaluate().isEmpty) return null;

  return texts.evaluate().map((e) => (e.widget as Text).data ?? '').join(' | ');
}

/// Opens [nickname]'s action menu on the team card.
Future<void> _openMemberMenu(PatrolIntegrationTester $, String nickname) async {
  await tapOnScreen($, $(E2eKeys.brandMemberMenu(nickname)));
}

/// Waits for [nickname]'s row on the team card to read [what].
Future<void> _waitForRow(
  PatrolIntegrationTester $,
  String nickname,
  bool Function(String row) what,
  String describe,
) => waitUntil(
  $,
  () => what(_textUnder(E2eKeys.brandMemberRow(nickname)) ?? ''),
  () =>
      '@$nickname\'s row to $describe (it reads '
      '${_textUnder(E2eKeys.brandMemberRow(nickname))})',
);

void main() {
  patrolTest(
    'an owner moves the budget, demotes, removes and re-adds a member by '
    'suggestion, and reads the launch hold and the quiz blocker',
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
          sponsorLaunchReserve,
          sponsorQuizCampaign,
          blackNickname,
        ].every((v) => v.isNotEmpty),
        isTrue,
        reason:
            'pass E2E_SPONSOR_LAUNCH_RESERVE, E2E_SPONSOR_QUIZ_CAMPAIGN and '
            'E2E_BLACK_NICKNAME (the `owner` role of scripts/e2e-sponsor.sh)',
      );

      final t = AppLocale.en.buildSync();
      final members = t.sponsor.brand.members;
      final billing = members.billing;

      await runRealApp($, () async {
        await signInAsWhite($);

        // The sign-in answers a moment later and sends the app to the lobby;
        // an address opened before that is overwritten.
        await $(BalancePill).waitUntilExists();
        await openPath($, '/brand/$sponsorSlug');

        // Read first: a campaign names one launch blocker at a time, the
        // first by the server's order, and once white holds the (empty) budget
        // the money blocker would hide this one.
        logStep('the draft quiz campaign says its quiz awaits review');
        await tapOnScreen($, $(sponsorQuizCampaign));
        await $(E2eKeys.campaignChecks).waitUntilExists();
        await showOnScreen(
          $,
          $(t.sponsor.brand.campaigns.blocked.quizNotReviewed),
        );

        logStep('back to the brand page for the team');
        await openPath($, '/brand/$sponsorSlug');

        logStep('the team card: white is the Owner, black holds the budget');
        await showOnScreen($, $(E2eKeys.brandMemberRow(whiteNickname)));
        await _waitForRow(
          $,
          blackNickname,
          (row) => row.contains(billing),
          'say it holds the budget',
        );

        logStep('white makes himself the billing member');
        await _openMemberMenu($, whiteNickname);
        await $(E2eKeys.brandMemberMakeBilling).tap();
        await _waitForRow(
          $,
          whiteNickname,
          (row) => row.contains(billing),
          'say it holds the budget',
        );
        await _waitForRow(
          $,
          blackNickname,
          (row) => !row.contains(billing),
          'no longer hold the budget',
        );

        logStep('black becomes an Analyst');
        await _openMemberMenu($, blackNickname);
        await $(members.changeRole).tap();
        await $(E2eKeys.brandMemberRole('analyst')).tap();
        await _waitForRow(
          $,
          blackNickname,
          (row) => row.contains(members.roleAnalyst),
          'read ${members.roleAnalyst}',
        );

        logStep('black is removed, after the confirmation');
        await _openMemberMenu($, blackNickname);
        await $(E2eKeys.brandMemberRemove).tap();
        await $(E2eKeys.brandMemberRemoveConfirm).tap();
        await waitUntil(
          $,
          () => find
              .byKey(E2eKeys.brandMemberRow(blackNickname))
              .evaluate()
              .isEmpty,
          () => '@$blackNickname to leave the team card',
        );

        logStep('black is added back by nickname suggestion, as a Manager');
        await tapOnScreen($, $(E2eKeys.brandTeamAdd));
        await $(E2eKeys.brandMemberAddNickname).enterText(blackNickname);
        await $(E2eKeys.brandMemberSuggestion(blackNickname)).tap();
        await $(E2eKeys.brandMemberAddRole).tap();
        await $(members.roleManager).last.tap();
        await $(E2eKeys.brandMemberAddSubmit).tap();
        await _waitForRow(
          $,
          blackNickname,
          (row) => row.contains(members.roleManager),
          'read ${members.roleManager}',
        );

        logStep('the statement shows the launch hold, paid by black');
        await showOnScreen($, $(E2eKeys.brandStatement));
        await $(E2eKeys.brandStatementRow(0)).waitUntilExists();

        final hold = t.sponsor.brand.statement.kind.campaignReserved;

        await waitUntil(
          $,
          () {
            final rows = [
              for (var i = 0; i < 20; i++)
                _textUnder(E2eKeys.brandStatementRow(i)),
            ].nonNulls;

            return rows.any(
              (row) =>
                  row.contains(hold) &&
                  row.contains(blackNickname) &&
                  RegExp(
                    '[-−]\\s*◎?\\s*${RegExp.escape(_whole(sponsorLaunchReserve))}'
                    r'(\.00)?(\s|\||$)',
                  ).hasMatch(row),
            );
          },
          () =>
              'a "$hold" row paid by @$blackNickname for -$sponsorLaunchReserve '
              '(rows: ${[for (var i = 0; i < 20; i++) _textUnder(E2eKeys.brandStatementRow(i))].nonNulls.toList()})',
        );
      });
    },
  );
}

/// [amount] as the client groups it: `110.00` reads `110`.
String _whole(String amount) {
  final value = double.parse(amount);

  return value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
}
