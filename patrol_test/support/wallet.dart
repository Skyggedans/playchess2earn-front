import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/withdrawal_code_field.dart';

import 'session.dart';
import 'waits.dart';

/// What the back repo's `scripts/e2e-wallet.sh` seeded, passed by
/// `tool/e2e_web.sh` to a file marked `// e2e-needs: wallet <role>`.
const walletRole = String.fromEnvironment('E2E_WALLET_ROLE');
const walletAdminEmail = String.fromEnvironment('E2E_WALLET_ADMIN_EMAIL');
const walletAvailable = String.fromEnvironment('E2E_WALLET_AVAILABLE');
const walletAllowance = String.fromEnvironment('E2E_WALLET_ALLOWANCE');
const walletDestination = String.fromEnvironment('E2E_WALLET_DESTINATION');
const walletRpcUrl = String.fromEnvironment('E2E_WALLET_RPC_URL');
const walletUsdt = String.fromEnvironment('E2E_WALLET_USDT');
const walletUsdc = String.fromEnvironment('E2E_WALLET_USDC');

/// The reason the admin gave for the rejected ID photo (`kyc` only), as the
/// seed wrote it.
///
/// Flutter splits a --dart-define value on commas and joins the pieces back
/// with ", ", so a reason with a comma would arrive with a space too many;
/// trimming the pieces undoes that.
final walletKycReason = const String.fromEnvironment(
  'E2E_WALLET_KYC_REASON',
).split(',').map((part) => part.trim()).join(', ');

/// White's nickname, from `scripts/e2e-accounts.sh`: how the admin's queue
/// names the verification to approve.
const _whiteNickname = String.fromEnvironment('E2E_WHITE_NICKNAME');

/// The backend the app talks to, from `patrol_test/e2e.json`.
const apiBaseUrl = String.fromEnvironment('baseUrl');

/// How long one request of the test's own may take: a stand that stops
/// answering fails the step that asked, by name, rather than the whole run.
const _requestTimeout = Duration(seconds: 20);

/// Fails at once, by name, when the seed did not reach the test — before a
/// wait for a balance that would time out a minute later for no visible
/// reason.
void requireWallet() {
  expect(
    [
      walletRole,
      walletAdminEmail,
      walletAvailable,
      walletAllowance,
      walletDestination,
      walletRpcUrl,
      walletUsdt,
      walletUsdc,
      _whiteNickname,
      apiBaseUrl,
    ].every((v) => v.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_WALLET_ROLE, E2E_WALLET_ADMIN_EMAIL, '
        'E2E_WALLET_AVAILABLE, E2E_WALLET_ALLOWANCE, E2E_WALLET_DESTINATION, '
        'E2E_WALLET_RPC_URL, E2E_WALLET_USDT and E2E_WALLET_USDC '
        '(scripts/e2e-wallet.sh prints them), E2E_WHITE_NICKNAME '
        '(scripts/e2e-accounts.sh) and baseUrl (patrol_test/e2e.json)',
  );

  if (walletRole != 'kyc') return;

  expect(
    walletKycReason,
    isNotEmpty,
    reason: 'the kyc seed prints E2E_WALLET_KYC_REASON',
  );
}

final _tokens = <String, String>{};

/// Signs [email] in with the players' shared password and returns the access
/// token — the way the test acts as somebody other than the browser's user.
Future<String> signInAs(String email) async {
  final cached = _tokens[email];

  if (cached != null) return cached;

  final login = await http
      .post(
        Uri.parse('$apiBaseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': email, 'password': password}),
      )
      .timeout(_requestTimeout);

  expect(
    login.statusCode,
    200,
    reason: 'POST /auth/login $email: ${login.body}',
  );

  final token =
      (jsonDecode(login.body) as Map<String, dynamic>)['accessToken'] as String;

  return _tokens[email] = token;
}

/// The admin approves withdrawal [id], the way a person on the payouts desk
/// would: from here on the server signs it and puts it on the chain.
Future<void> approveWithdrawal(int id) async {
  final response = await apiPost(
    walletAdminEmail,
    '/admin/withdrawals/$id/approve',
  );

  expect(
    response.statusCode,
    200,
    reason: 'POST /admin/withdrawals/$id/approve: ${response.body}',
  );
  logStep('the admin approved withdrawal #$id');
}

/// The id of white's verification waiting in the admin's queue.
Future<int> pendingKycId() async {
  final response = await apiGet(walletAdminEmail, '/admin/kyc?status=PENDING');

  expect(
    response.statusCode,
    200,
    reason: 'GET /admin/kyc?status=PENDING: ${response.body}',
  );

  final queue = (jsonDecode(response.body) as List)
      .cast<Map<String, dynamic>>();

  final mine = queue.where((v) => v['nickname'] == _whiteNickname).toList();

  expect(
    mine,
    hasLength(1),
    reason:
        'one PENDING verification for $_whiteNickname in the admin\'s queue '
        '(it holds ${response.body})',
  );

  return mine.single['id'] as int;
}

/// The admin approves verification [id] with the document read off its photo
/// (EG-844). The number is unique to the run and the verification, so the
/// server's duplicate check never holds it as one seen on another account.
Future<void> approveKyc(int id) async {
  final response = await apiPost(
    walletAdminEmail,
    '/admin/kyc/$id/approve',
    body: {
      'country': 'DE',
      'documentType': 'PASSPORT',
      'documentNumber': 'E2E$id${DateTime.now().millisecondsSinceEpoch}',
    },
  );

  expect(
    response.statusCode,
    200,
    reason: 'POST /admin/kyc/$id/approve: ${response.body}',
  );
  logStep('the admin approved verification #$id');
}

/// White's withdrawals as the server lists them (`GET /wallet/withdrawals`),
/// newest first.
Future<List<Map<String, dynamic>>> whiteWithdrawals() async {
  final response = await apiGet(whiteEmail, '/wallet/withdrawals');

  expect(
    response.statusCode,
    200,
    reason: 'GET /wallet/withdrawals: ${response.body}',
  );

  return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
}

/// What [address] holds of the stand's mock USDT, in dollars, read straight
/// from the chain (Anvil answers any origin, so the browser may ask it).
///
/// `balanceOf(address)`: the selector `0x70a08231` and the address padded to
/// 32 bytes; the token has 6 decimals.
Future<double> usdtBalanceOf(String address) async {
  final padded = address.toLowerCase().replaceFirst('0x', '').padLeft(64, '0');

  final response = await http
      .post(
        Uri.parse(walletRpcUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'jsonrpc': '2.0',
          'id': 1,
          'method': 'eth_call',
          'params': [
            {'to': walletUsdt, 'data': '0x70a08231$padded'},
            'latest',
          ],
        }),
      )
      .timeout(_requestTimeout);

  expect(
    response.statusCode,
    200,
    reason: 'eth_call balanceOf on $walletRpcUrl: ${response.body}',
  );

  final answer = jsonDecode(response.body) as Map<String, dynamic>;
  final result = answer['result'] as String?;

  expect(result, isNotNull, reason: 'eth_call balanceOf: ${response.body}');

  final units = BigInt.parse(result!.replaceFirst('0x', ''), radix: 16);

  return units.toDouble() / 1e6;
}

/// What the withdrawal screen's status chip says, or null while there is no
/// screen.
String? withdrawalChip(PatrolIntegrationTester $) {
  final label = find.descendant(
    of: find.byKey(E2eKeys.withdrawStatusChip),
    matching: find.byType(Text),
  );

  return label.evaluate().isEmpty
      ? null
      : $.tester.widget<Text>(label.first).data;
}

/// Waits for the withdrawal form's primary button to read [label]: "Continue"
/// within the no-KYC allowance, "Verify identity to continue" past it.
Future<void> waitForWithdrawButton(PatrolIntegrationTester $, String label) =>
    waitUntil(
      $,
      () => find
          .descendant(
            of: find.byKey(E2eKeys.withdrawContinue),
            matching: find.text(label),
          )
          .evaluate()
          .isNotEmpty,
      () => 'the form\'s button to read "$label"',
    );

/// Fails the test when the summary asks for an e-mailed code.
///
/// The stand switches the code off (CRYPTO_WITHDRAWAL_CONFIRMATION_ENABLED=
/// false), so `POST /wallet/withdrawal-code` answers 404 and the summary
/// carries no code field. A field here is a code that nothing checks, e-mailed
/// all the same (EG-593). Called once the summary is drawn: the code request
/// has answered by then.
void expectNoCodeField(PatrolIntegrationTester $) {
  expect(
    find.byType(WithdrawalCodeField).evaluate(),
    isEmpty,
    reason:
        'the stand checks no code, so the summary must ask for none: '
        '/wallet/withdrawal-code should answer 404',
  );
  logStep('the summary asks for no code');
}

/// A GET [path] as [email], the way the app would send it (the signed-in
/// token, the stand's base URL, a bounded wait). Public for the other seeds'
/// helpers; the status is the caller's to judge.
Future<http.Response> apiGet(String email, String path) async => http
    .get(
      Uri.parse('$apiBaseUrl$path'),
      headers: {'Authorization': 'Bearer ${await signInAs(email)}'},
    )
    .timeout(_requestTimeout);

/// A POST [path] as [email], with a JSON [body] when given.
Future<http.Response> apiPost(
  String email,
  String path, {
  Map<String, Object?>? body,
}) async => http
    .post(
      Uri.parse('$apiBaseUrl$path'),
      headers: {
        'Authorization': 'Bearer ${await signInAs(email)}',
        if (body != null) 'Content-Type': 'application/json',
      },
      body: body == null ? null : jsonEncode(body),
    )
    .timeout(_requestTimeout);
