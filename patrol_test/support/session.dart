import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import 'board.dart';
import 'finders.dart' show waitGone;
import 'waits.dart';

/// The three defines every web E2E is compiled with; `tool/e2e_web.sh` passes
/// them from `scripts/e2e-accounts.sh`'s output.
const whiteEmail = String.fromEnvironment('E2E_WHITE_EMAIL');
const password = String.fromEnvironment('E2E_PASSWORD');
const blackNickname = String.fromEnvironment('E2E_BLACK_NICKNAME');

/// Fails at once, by name, when a define is missing — before a sign-in that
/// would fail sixty seconds later for no visible reason.
void requireCredentials() {
  expect(
    [whiteEmail, password, blackNickname].every((v) => v.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_WHITE_EMAIL, E2E_PASSWORD and '
        'E2E_BLACK_NICKNAME (scripts/e2e-accounts.sh prints them)',
  );
}

/// From the signed-out lobby to the signed-in one, as white.
Future<void> signInAsWhite(PatrolIntegrationTester $) async =>
    signInAs($, whiteEmail);

/// The same, for a seeded account that is not one of the two players — a
/// moderator, a brand's member — whose password is the players' [password].
Future<void> signInAs(PatrolIntegrationTester $, String email) async {
  logStep('signed out in the lobby; opening the sign-in page');
  await $(E2eKeys.signInEntry).tap();

  logStep('signing in as $email');
  await $(E2eKeys.signInEmail).enterText(email);
  await $(E2eKeys.signInPassword).enterText(password);
  await $(E2eKeys.signInSubmit).tap();
}

/// Joins the free public game black posted and waits for its board, in the
/// start position and taking white's moves.
Future<void> joinBlacksGame(PatrolIntegrationTester $) async {
  // The session first, read off the header: the lobby is public, so black's
  // row and its Join are on the page for a signed-out visitor too, and a press
  // before the login has stored its token is a guest's press — it goes to the
  // sign-in form and takes no seat. The header stops offering Sign in the
  // moment the token lands, which is the moment the press works (EG-682).
  logStep('waiting for the header to stop offering Sign in');
  await waitGone($, find.byKey(E2eKeys.signInEntry), 'the signed-out header');

  logStep('waiting for $blackNickname\'s game in the lobby');

  final join = $(E2eKeys.lobbyJoin(blackNickname));

  await join.waitUntilExists();
  await $.tester.ensureVisible(join.first);
  await join.tap();

  logStep('joined; waiting for the board');
  await waitForBoard($);
}

/// Resigns through the game controls: the flag, then the confirmation's Send.
Future<void> resign(PatrolIntegrationTester $) async {
  logStep('resigning');
  await $(E2eKeys.gameResign).tap();
  await $(E2eKeys.gameResignConfirm).tap();
}

/// Offers a draw through the game controls: the "…" menu's draw, then the
/// confirmation's Send. The menu is where every tier keeps it since the bar
/// took the one set of controls (EG-731).
///
/// Both steps because "Confirm resign & draw offers" is on for a seeded
/// account — it is the server's default — and that is what the preference
/// buys. An account with it off sends on the first tap and no Send appears.
Future<void> offerDraw(PatrolIntegrationTester $) async {
  logStep('offering a draw');
  await $(E2eKeys.gameMoreMenu).tap();
  await $(E2eKeys.gameOfferDraw).tap();
  await $(E2eKeys.gameOfferDrawConfirm).tap();
}

/// Waits for the result card to show [headline] ("You lost") and, when given,
/// the series [score] ("0 – 1") on its figure.
Future<void> waitForResult(
  PatrolIntegrationTester $,
  String headline, {
  String? score,
}) async {
  await $(E2eKeys.gameResult).waitUntilVisible();
  expect($(E2eKeys.gameResult).$(headline), findsOneWidget);
  logStep('the result says $headline');

  if (score == null) return;

  await waitUntil(
    $,
    () => _seriesScore($) == score,
    () => 'the card to show the score $score (it shows ${_seriesScore($)})',
  );
  logStep('the score is $score');
}

/// Waits for the result card to leave the screen — a new round has opened.
Future<void> waitForResultToGo(PatrolIntegrationTester $) => waitUntil(
  $,
  () => !$(E2eKeys.gameResult).exists,
  () => 'the result card to go',
);

String? _seriesScore(PatrolIntegrationTester $) {
  final finder = $(E2eKeys.gameSeriesScore);

  if (!finder.exists) return null;

  return $.tester.widget<Text>(finder.first).data;
}
