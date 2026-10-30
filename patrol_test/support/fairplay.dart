import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:patrol/patrol.dart';

import 'session.dart';
import 'waits.dart';

/// What the back repo's `scripts/e2e-fairplay.sh` seeded, passed by
/// `tool/e2e_web.sh` to a file marked `// e2e-needs: fairplay <role>`.
const fairPlayCaseId = String.fromEnvironment('E2E_FAIRPLAY_CASE_ID');
const fairPlayGameId = String.fromEnvironment('E2E_FAIRPLAY_GAME_ID');
const fairPlayAccused = String.fromEnvironment('E2E_FAIRPLAY_ACCUSED');
const fairPlayOpponent = String.fromEnvironment('E2E_FAIRPLAY_OPPONENT');
const fairPlayClawback = String.fromEnvironment('E2E_FAIRPLAY_CLAWBACK');
const fairPlayRefund = String.fromEnvironment('E2E_FAIRPLAY_REFUND');
const fairPlayPanel = String.fromEnvironment('E2E_FAIRPLAY_PANEL');

/// The moderator whose vote passed the sentence, what the verdict's fine took
/// for the panel, and what of it reached them (EG-667). The other four seats
/// on the case are names that belong to nobody, so the fee is the whole fine.
const fairPlayModerator = String.fromEnvironment('E2E_FAIRPLAY_MODERATOR');
const fairPlayModeratorNickname = String.fromEnvironment(
  'E2E_FAIRPLAY_MODERATOR_NICKNAME',
);
const fairPlayFine = String.fromEnvironment('E2E_FAIRPLAY_FINE');
const fairPlayModFee = String.fromEnvironment('E2E_FAIRPLAY_MOD_FEE');

/// The appeal the `panelist` seed leaves open in front of its panel, and what
/// the appellant wrote on it — which the server sends to a seated reviewer and
/// to nobody else (EG-670, EG-572).
const fairPlayAppealId = String.fromEnvironment('E2E_FAIRPLAY_APPEAL_ID');
const fairPlayStatement = String.fromEnvironment('E2E_FAIRPLAY_STATEMENT');

const fairPlayAccusedAvailable = String.fromEnvironment(
  'E2E_FAIRPLAY_ACCUSED_AVAILABLE',
);

const fairPlayOpponentAvailable = String.fromEnvironment(
  'E2E_FAIRPLAY_OPPONENT_AVAILABLE',
);

/// The backend the app talks to, from `patrol_test/e2e.json`.
const _baseUrl = String.fromEnvironment('baseUrl');

/// Fails at once, by name, when the moderator half of the seed did not reach
/// the test (EG-667).
void requireFairPlayModerator() {
  expect(
    [
      fairPlayModerator,
      fairPlayModeratorNickname,
      fairPlayFine,
      fairPlayModFee,
    ].every((v) => v.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_FAIRPLAY_MODERATOR, '
        'E2E_FAIRPLAY_MODERATOR_NICKNAME, E2E_FAIRPLAY_FINE and '
        'E2E_FAIRPLAY_MOD_FEE (scripts/e2e-fairplay.sh moderator prints them)',
  );
}

/// Fails at once, by name, when the panel half of the seed did not reach the
/// test (EG-670).
void requireFairPlayPanel() {
  expect(
    [
      fairPlayPanel,
      fairPlayAppealId,
      fairPlayStatement,
    ].every((v) => v.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_FAIRPLAY_PANEL, E2E_FAIRPLAY_APPEAL_ID and '
        'E2E_FAIRPLAY_STATEMENT (scripts/e2e-fairplay.sh panelist prints them)',
  );
}

/// Fails at once, by name, when the seed did not reach the test — before a
/// wait for a lock screen that would time out a minute later for no visible
/// reason.
void requireFairPlay() {
  expect(
    [
      fairPlayCaseId,
      fairPlayGameId,
      fairPlayAccused,
      fairPlayOpponent,
      fairPlayClawback,
      fairPlayRefund,
      fairPlayPanel,
      fairPlayAccusedAvailable,
      fairPlayOpponentAvailable,
      _baseUrl,
    ].every((v) => v.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_FAIRPLAY_CASE_ID, E2E_FAIRPLAY_GAME_ID, '
        'E2E_FAIRPLAY_ACCUSED, E2E_FAIRPLAY_OPPONENT, E2E_FAIRPLAY_CLAWBACK, '
        'E2E_FAIRPLAY_REFUND and E2E_FAIRPLAY_PANEL (scripts/e2e-fairplay.sh '
        'prints them) and baseUrl (patrol_test/e2e.json)',
  );
}

/// Opens [path] the way a typed address would: through the app's router.
///
/// Used where a player would follow a link or the address bar rather than a
/// menu the test has no key for (`/@me/games`, `/notifications`), and for the
/// browser's Back, which Patrol cannot press.
Future<void> openPath(PatrolIntegrationTester $, String path) async {
  logStep('opening $path');
  GoRouter.of($.tester.element(find.byType(Navigator).first)).go(path);
  await $.pump(const Duration(milliseconds: 300));
}

/// [amount] as the client prints money in a sentence: `$10.50`, and a whole
/// figure either way (`$19` or `$19.00` — `formatCoinAmount` drops the cents).
RegExp dollars(String amount) {
  final value = double.parse(amount);
  final cents = value.toStringAsFixed(2);

  return value == value.roundToDouble()
      ? RegExp('\\\$${value.toStringAsFixed(0)}(\\.00)?(?![0-9])')
      : RegExp(RegExp.escape('\$$cents'));
}

/// The header's balance pill: the figure alone, always with cents (`29.50`).
RegExp pillFigure(double value) =>
    RegExp('(^|[^0-9.])${RegExp.escape(value.toStringAsFixed(2))}(\$|[^0-9])');

/// The appeal panel's four moderators each vote on [caseId] — the people on
/// the other side of the appeal, played from the test over HTTP, the way black
/// plays its side of a game in k6.
///
/// Every seat must be filled for the panel to decide, and the seed's panel is
/// exactly these four (`scripts/e2e-fairplay.sh`), so four votes of [choice]
/// decide the appeal: `NOT_GUILTY` overturns the verdict.
Future<void> panelVotes(int caseId, String choice) async {
  // Trimmed: Flutter splits a --dart-define value on commas and joins the
  // pieces back with ", ", so the second address onwards arrives with a space.
  final emails = fairPlayPanel.split(',').map((e) => e.trim());

  for (final email in emails) {
    final login = await http.post(
      Uri.parse('$_baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': email, 'password': password}),
    );

    expect(
      login.statusCode,
      200,
      reason: 'POST /auth/login $email: ${login.body}',
    );

    final token =
        (jsonDecode(login.body) as Map<String, dynamic>)['accessToken'];

    final vote = await http.post(
      Uri.parse('$_baseUrl/tribunal/cases/$caseId/vote'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'choice': choice,
        'rationale':
            'Re-checked with the statement in hand: the moves are book prep, '
            'not an engine.',
      }),
    );

    expect(
      vote.statusCode,
      anyOf(200, 204),
      reason: 'POST /tribunal/cases/$caseId/vote as $email: ${vote.body}',
    );
    logStep('$email voted $choice on appeal #$caseId');
  }
}

/// The appeal the white player just filed on the seeded case, read as white
/// would read it — the id the panel has to vote on.
Future<int> filedAppealId() async {
  final login = await http.post(
    Uri.parse('$_baseUrl/auth/login'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'username': whiteEmail, 'password': password}),
  );

  expect(
    login.statusCode,
    200,
    reason: 'POST /auth/login $whiteEmail: ${login.body}',
  );

  final token = (jsonDecode(login.body) as Map<String, dynamic>)['accessToken'];
  final state = await http.get(
    Uri.parse('$_baseUrl/tribunal/cases/$fairPlayCaseId/appeal'),
    headers: {'Authorization': 'Bearer $token'},
  );

  expect(
    state.statusCode,
    200,
    reason: 'GET /tribunal/cases/$fairPlayCaseId/appeal: ${state.body}',
  );

  final appealId =
      (jsonDecode(state.body) as Map<String, dynamic>)['appealCaseId'];

  expect(
    appealId,
    isNotNull,
    reason: 'case #$fairPlayCaseId has no appeal yet',
  );

  return appealId as int;
}
