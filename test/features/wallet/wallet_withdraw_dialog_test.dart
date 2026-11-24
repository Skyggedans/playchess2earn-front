import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/kyc/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/withdrawal_code_refusal.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/withdrawal_kyc_gate.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/create_wallet_withdrawal_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_withdrawal_quote_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/request_wallet_withdrawal_code_use_case.dart';
import 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_withdraw_dialog.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_buckets.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/withdrawal_code_field.dart';

import '../../support/fake_support_chat.dart';

const _networks = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 3,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: '',
    withdrawalEtaMinutes: 5,
  ),
];

const _tron = WalletNetworkInfo(
  network: .trx,
  supportedTokens: [.usdt, .usdc],
  confirmationsRequired: 19,
  withdrawalFeeUsd: 2,
  minWithdrawalUsd: 5,
  dailyWithdrawalLimitUsd: 1000,
  explorerTxUrl: '',
);

const _balance = WalletBalance(
  availableUsd: 482.5,
  pendingUsd: 105,
  currency: 'USD',
  escrowUsd: 45,
  escrowStakeCount: 3,
  pendingWithdrawalUsd: 60,
  pendingWithdrawalCount: 1,
);

const _quote = WalletWithdrawalQuote(
  network: .eth,
  areWithdrawalsEnabled: true,
  feeUsd: 1,
  minAmountUsd: 5,
  dailyLimitUsd: 1000,
  dailyRemainingUsd: 250,
  availableUsd: 482.5,
  // The lower of the balance and what is left of today's limit.
  maxAmountUsd: 250,
  isValid: true,
);

Future<void> _pump(
  WidgetTester tester, {
  WalletWithdrawalQuote quote = _quote,
  _QuotingRepository? repository,
  Size surface = const Size(1000, 1400),
  List<WalletNetworkInfo> networks = _networks,
  bool isRouted = false,
  KycStanding? standing,
  FakeSupportChat? chat,
}) async {
  await tester.binding.setSurfaceSize(surface);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final wallet = repository ?? _QuotingRepository(answer: quote);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        kycStandingProvider.overrideWith(
          (ref) async => standing ?? _standing(.notStarted),
        ),
        supportChatBridgeProvider.overrideWithValue(chat ?? FakeSupportChat()),
        walletNetworksProvider.overrideWith((ref) async => networks),
        walletBalanceProvider.overrideWith((ref) async => _balance),
        walletWithdrawalQuoteProvider(
          WalletNetwork.eth,
        ).overrideWith((ref) async => quote),
        walletWithdrawalQuoteProvider(
          WalletNetwork.trx,
        ).overrideWith((ref) async => quote.copyWith(network: .trx)),
        getWalletWithdrawalQuoteUseCaseProvider.overrideWithValue(
          GetWalletWithdrawalQuoteUseCase(repository: wallet),
        ),
        requestWalletWithdrawalCodeUseCaseProvider.overrideWithValue(
          RequestWalletWithdrawalCodeUseCase(repository: wallet),
        ),
        createWalletWithdrawalUseCaseProvider.overrideWithValue(
          CreateWalletWithdrawalUseCase(repository: wallet),
        ),
      ],
      child: TranslationProvider(
        child: isRouted
            ? MaterialApp.router(
                theme: darkTheme,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: AppLocaleUtils.supportedLocales,
                routerConfig: _router(),
              )
            : MaterialApp(
                theme: darkTheme,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: AppLocaleUtils.supportedLocales,
                home: const Scaffold(
                  body: WalletWithdrawDialog(availableUsd: 482.5),
                ),
              ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// The form under a router, with stand-ins for the two places a filed
/// withdrawal can send the user.
GoRouter _router() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) =>
          const Scaffold(body: WalletWithdrawDialog(availableUsd: 482.5)),
    ),
    GoRoute(
      path: '/wallet/withdraw/:id',
      builder: (_, state) =>
          Scaffold(body: Text('request ${state.pathParameters['id']}')),
    ),
    GoRoute(
      path: '/settings/verification',
      builder: (_, _) => const Scaffold(body: Text('identity check page')),
    ),
  ],
);

const _filedWithdrawal = WalletWithdrawal(
  id: 12,
  network: .eth,
  token: .usdt,
  toAddress: _address,
  amount: 80,
  feeUsd: 1,
  totalChargeUsd: 80,
  netAmount: 79,
  feeMode: .deducted,
  status: .requested,
);

/// The account's identity check, as the KYC feature reads it.
KycStanding _standing(KycStatus status) => KycStanding(
  status: status,
  isVerified: status == .approved,
  reviewEtaHours: 24,
  canSubmit: false,
  maxDocumentBytes: 4194304,
);

/// Answers the one-shot quote the confirmation step asks for, and records what
/// it was asked — the amount reaching the server is the thing under test.
class _QuotingRepository implements WalletRepository {
  _QuotingRepository({this.answer = _quote, this.code});

  final WalletWithdrawalQuote answer;

  /// Null means this deployment does not ask for a confirmation code — the
  /// server answers the request with a 404 and the summary carries no boxes.
  final WalletWithdrawalCode? code;

  /// What the code request fails with instead of answering, if anything.
  Object? codeFailure;

  /// Held open until completed: the code request has not answered yet.
  Completer<void>? codeAnswer;

  final List<double?> amountsAsked = [];
  final List<String?> codesSubmitted = [];

  /// How many codes were asked for.
  int codesAsked = 0;

  /// What a filing answers with; null keeps the old "throws" behaviour.
  WalletWithdrawal? filed;

  /// The identity gate a filing is refused with (a 403), if any.
  WithdrawalKycGate? kycRefusal;

  @override
  Future<WalletWithdrawalQuote> getWithdrawalQuote({
    required WalletNetwork network,
    double? amount,
  }) async {
    amountsAsked.add(amount);

    return answer;
  }

  @override
  Future<WalletWithdrawalCode> requestWithdrawalCode({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
  }) async {
    codesAsked++;

    await codeAnswer?.future;

    final failure = codeFailure;

    if (failure != null) throw failure;

    final issued = code;

    if (issued == null) throw const WithdrawalCodeNotOfferedException();

    return issued;
  }

  /// What the server refuses this submission with, if anything.
  WithdrawalCodeRefusal? refuseWith;

  @override
  Future<WalletWithdrawal> withdraw({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    String? confirmationCode,
  }) async {
    codesSubmitted.add(confirmationCode);

    final gate = kycRefusal;

    if (gate != null) throw WithdrawalKycException(gate);

    final refusal = refuseWith;

    if (refusal != null) throw WithdrawalCodeException(refusal);

    final result = filed;

    if (result != null) return result;

    throw Exception('filed');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _code = WalletWithdrawalCode(
  sentTo: 'a\u2022\u2022\u2022@example.com',
  expiresAt: DateTime.now().add(const Duration(minutes: 10)),
  resendAvailableAt: DateTime.now().add(const Duration(seconds: 60)),
  codeLength: 6,
  attemptsAllowed: 5,
);

/// The confirm step's only fields are the code boxes, so index is position.
Future<void> _enterCode(WidgetTester tester, String code) async {
  for (final (index, digit) in code.characters.indexed) {
    await tester.enterText(find.byType(TextField).at(index), digit);
    await tester.pumpAndSettle();
  }
}

/// A well-formed ERC-20 destination — the form refuses to advance without one.
const _address = '0x71C7656EC7ab88b098defB751B7401B5f6d8976F';

Future<void> _enterAddress(
  WidgetTester tester, [
  String address = _address,
]) async {
  await tester.enterText(find.byType(TextField).first, address);
  await tester.pumpAndSettle();
}

Future<void> _continueToSummary(WidgetTester tester) async {
  await _enterAddress(tester);
  // On a phone the form is taller than the viewport, so the action has to be
  // scrolled to before it can be tapped.
  await tester.ensureVisible(find.byKey(E2eKeys.withdrawContinue));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(E2eKeys.withdrawContinue));
  await tester.pumpAndSettle();
}

Future<void> _enterAmount(WidgetTester tester, String amount) async {
  await tester.enterText(find.byType(TextField).last, amount);
  await tester.pumpAndSettle();
}

final _allowanceQuote = _quote.copyWith(
  unverifiedAllowanceUsd: 500,
  unverifiedUsedUsd: 420,
  unverifiedRemainingUsd: 80,
);

/// Answers the platform's clipboard channel, and puts it back afterwards.
void _mockClipboard(
  WidgetTester tester,
  Future<Object?> Function(MethodCall call) handler,
) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => switch (call.method) {
      'Clipboard.getData' => handler(call),
      // The text field's own probes of the platform, answered "no".
      'Clipboard.hasStrings' => <String, dynamic>{'value': false},
      'LiveText.isLiveTextInputAvailable' => false,
      _ => null,
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

final _invalidLine = find.text(
  "This doesn't look like an address for Ethereum · ERC-20 — check the "
  'first characters and the length',
);

double _continueOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(of: find.text('Continue'), matching: find.byType(Opacity))
          .first,
    )
    .opacity;

void main() {
  testWidgets('the form says where the money that is not available went', (
    tester,
  ) async {
    // "Available" on its own reads as "all you have", and a stake sitting in
    // escrow looks like money that went missing.
    await _pump(tester);

    expect(find.text('AVAILABLE'), findsOneWidget);
    expect(find.text(r'$482.50'), findsOneWidget);
    expect(find.text('IN ESCROW'), findsOneWidget);
    expect(find.text(r'$45.00'), findsOneWidget);
    expect(find.text('PENDING WITHDRAWAL'), findsOneWidget);
    expect(find.text(r'$60.00'), findsOneWidget);
  });

  testWidgets('the held buckets say what is holding them', (tester) async {
    await _pump(tester);

    expect(find.text('staked in 3 games in progress'), findsOneWidget);
    expect(find.text('1 request processing'), findsOneWidget);
  });

  testWidgets('the buckets survive a phone', (tester) async {
    // A dialog on a 390px screen draws far narrower than its 440px ceiling,
    // and "PENDING WITHDRAWAL" is the label that finds the edge first.
    await _pump(tester, surface: const Size(390, 844));

    expect(tester.takeException(), isNull);
    expect(find.text('IN ESCROW'), findsOneWidget);
    expect(find.text('PENDING WITHDRAWAL'), findsOneWidget);
  });

  testWidgets('the summary survives a phone', (tester) async {
    await _pump(tester, surface: const Size(390, 844));
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Confirm withdrawal'), findsOneWidget);
    expect(find.text('0x71C7…976F'), findsOneWidget);
  });

  testWidgets('the network fee is subtracted from what will be received', (
    tester,
  ) async {
    // The whole point of the screen: the number under "You'll receive" is not
    // the number that was typed.
    await _pump(tester);
    await _enterAmount(tester, '50');

    expect(find.text(r'$50.00'), findsOneWidget);
    expect(find.text(r'− $1.00'), findsOneWidget);
    expect(find.text(r'$49.00'), findsOneWidget);
  });

  testWidgets('the button names the amount that will actually arrive', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(find.text(r'Withdraw $49.00'), findsOneWidget);
  });

  testWidgets('nothing is receivable while the amount is under the fee', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '0.50');

    // Never a negative: there is simply nothing to send.
    expect(find.text(r'$0.00'), findsOneWidget);
  });

  testWidgets('max fills in the lower of the balance and the daily limit', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('Max'));
    await tester.pumpAndSettle();

    // The balance is $482.50, but only $250 of today's limit is left.
    expect(find.text(r'$250.00'), findsWidgets);
  });

  testWidgets('the summary states exactly what will be sent', (tester) async {
    await _pump(tester);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(find.text('Confirm withdrawal'), findsOneWidget);
    expect(find.text(r'$50.00'), findsOneWidget);
    expect(find.text(r'− $1.00'), findsOneWidget);
    expect(find.text('Ethereum · ERC-20'), findsOneWidget);
    expect(find.text('USDT'), findsOneWidget);
    expect(find.text('0x71C7…976F'), findsOneWidget);
    expect(find.text(r'$49.00'), findsOneWidget);
  });

  testWidgets('the summary is asked about the amount that was typed', (
    tester,
  ) async {
    // The step is a real server check, not a re-print of the form's own sums:
    // a quote fetched without the amount could not refuse this one.
    final repository = _QuotingRepository();

    await _pump(tester, repository: repository);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(repository.amountsAsked, [50.0]);
  });

  testWidgets('going back returns the form as it was typed', (tester) async {
    await _pump(tester);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Destination address'), findsOneWidget);
    expect(find.text(_address), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
  });

  testWidgets('an address for the wrong chain never reaches the summary', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '50');
    // A Tron address, on an Ethereum withdrawal.
    await _enterAddress(tester, 'TQrY8mFhWzXkD4vNpL2cJ7aB9eU6tG3sHx');
    await tester.tap(find.text('Continue'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Confirm withdrawal'), findsNothing);
    expect(_invalidLine, findsOneWidget);
  });

  testWidgets('the address error shows while typing and clears once the '
      'address is fixed', (tester) async {
    await _pump(tester);
    await _enterAmount(tester, '50');
    await _enterAddress(tester, '0x123');

    expect(_invalidLine, findsOneWidget);

    await _enterAddress(tester);

    expect(_invalidLine, findsNothing);
  });

  testWidgets('a valid address says its format fits the network', (
    tester,
  ) async {
    await _pump(tester);

    expect(
      find.text(
        'Paste the address of a wallet you control, and check that it is on '
        'the same network.',
      ),
      findsOneWidget,
    );

    await _enterAddress(tester);

    expect(
      find.text('Address format is valid for Ethereum · ERC-20'),
      findsOneWidget,
    );
    expect(_invalidLine, findsNothing);
  });

  testWidgets('Continue stays off while the address is invalid', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '50');

    expect(_continueOpacity(tester), lessThan(1));

    await _enterAddress(tester, '0x123');

    expect(_continueOpacity(tester), lessThan(1));

    await _enterAddress(tester);

    expect(_continueOpacity(tester), 1);
  });

  testWidgets('switching the network re-checks the address', (tester) async {
    // Tron is preselected when offered.
    await _pump(tester, networks: [..._networks, _tron]);
    await _enterAddress(tester);

    expect(
      find.text(
        "This doesn't look like an address for Tron · TRC-20 — check the "
        'first characters and the length',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('ERC-20'));
    await tester.pumpAndSettle();

    expect(
      find.text('Address format is valid for Ethereum · ERC-20'),
      findsOneWidget,
    );
  });

  testWidgets('a stale server error clears once the address is edited', (
    tester,
  ) async {
    await _pump(
      tester,
      quote: _quote.copyWith(
        isValid: false,
        rejectionReason: 'Daily withdrawal limit exceeded',
      ),
    );
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(find.text('Daily withdrawal limit exceeded'), findsOneWidget);

    await _enterAddress(tester, '${_address}0');

    expect(find.text('Daily withdrawal limit exceeded'), findsNothing);
  });

  testWidgets('a refusal from the server stops the summary', (tester) async {
    // The quote reports a refusal rather than throwing it, so an invalid one
    // has to be read, not caught.
    await _pump(
      tester,
      quote: _quote.copyWith(
        isValid: false,
        rejectionReason: 'Daily withdrawal limit exceeded',
      ),
    );
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(find.text('Confirm withdrawal'), findsNothing);
    expect(find.text('Daily withdrawal limit exceeded'), findsOneWidget);
  });

  testWidgets('a server without the code step opens a summary with no code', (
    tester,
  ) async {
    // The state every client is in until the flag is flipped: the summary is a
    // summary, and the button fires.
    final repository = _QuotingRepository();

    await _pump(tester, repository: repository);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(find.text('Confirm withdrawal'), findsOneWidget);
    expect(find.byType(WithdrawalCodeField), findsNothing);

    await tester.tap(find.text(r'Withdraw $49.00'));
    await tester.pumpAndSettle();

    expect(repository.codesSubmitted, [null]);
  });

  testWidgets('a throttled code request says to wait and stays on the form', (
    tester,
  ) async {
    final repository = _QuotingRepository(code: _code)
      ..codeFailure = const WithdrawalCodeException(.throttled);

    await _pump(tester, repository: repository);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(
      find.text('Too many code requests. Wait a little and try again.'),
      findsOneWidget,
    );
    expect(find.text('Confirm withdrawal'), findsNothing);
    expect(find.byKey(E2eKeys.withdrawContinue), findsOneWidget);
  });

  testWidgets('a failed code request stays on the form', (tester) async {
    // Only a server without the code step may skip it. A code request that
    // simply failed must not open a summary that then cannot be confirmed.
    final repository = _QuotingRepository(code: _code)
      ..codeFailure = Exception('the server is down');

    await _pump(tester, repository: repository);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(
      find.textContaining("The withdrawal didn't go through"),
      findsOneWidget,
    );
    expect(find.text('Confirm withdrawal'), findsNothing);
    expect(find.byKey(E2eKeys.withdrawContinue), findsOneWidget);
  });

  testWidgets('a second tap while the code is on its way asks for no second '
      'code', (tester) async {
    final answer = Completer<void>();
    final repository = _QuotingRepository(code: _code)..codeAnswer = answer;

    await _pump(tester, repository: repository);
    await _enterAmount(tester, '50');
    await _enterAddress(tester);
    await tester.ensureVisible(find.byKey(E2eKeys.withdrawContinue));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(E2eKeys.withdrawContinue));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(repository.codesAsked, 1);

    await tester.tap(find.byKey(E2eKeys.withdrawContinue));
    await tester.pump(const Duration(milliseconds: 50));

    expect(repository.codesAsked, 1);
    expect(repository.amountsAsked, hasLength(1));

    answer.complete();
    await tester.pumpAndSettle();

    expect(find.byType(WithdrawalCodeField), findsOneWidget);
  });

  testWidgets('a code is asked for, and nothing goes until it is finished', (
    tester,
  ) async {
    final repository = _QuotingRepository(code: _code);

    await _pump(tester, repository: repository);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(find.byType(WithdrawalCodeField), findsOneWidget);
    expect(
      find.textContaining('a\u2022\u2022\u2022@example.com'),
      findsOneWidget,
    );

    // Half a code is not a code.
    await _enterCode(tester, '123');

    final dimmed = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.text(r'Withdraw $49.00'),
            matching: find.byType(Opacity),
          )
          .first,
    );

    expect(dimmed.opacity, lessThan(1));
    expect(repository.codesSubmitted, isEmpty);
  });

  testWidgets('the finished code is what reaches the server', (tester) async {
    final repository = _QuotingRepository(code: _code);

    await _pump(tester, repository: repository);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);
    await _enterCode(tester, '123456');

    await tester.tap(find.text(r'Withdraw $49.00'));
    await tester.pumpAndSettle();

    expect(repository.codesSubmitted, ['123456']);
  });

  testWidgets('a pasted code fills the whole row', (tester) async {
    // People paste these. A row that ate all but the first digit would be
    // unusable for the commonest thing anybody does with it.
    final repository = _QuotingRepository(code: _code);

    await _pump(tester, repository: repository);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    await tester.enterText(find.byType(TextField).at(0), '654321');
    await tester.pumpAndSettle();

    await tester.tap(find.text(r'Withdraw $49.00'));
    await tester.pumpAndSettle();

    expect(repository.codesSubmitted, ['654321']);
  });

  // They share a status and a screen but not a remedy: an expired code has a
  // button, a wrong one has another try, and a throttled one has a clock. So
  // each says its own thing, and the summary stays put either way.
  for (final (refusal, message) in [
    (
      WithdrawalCodeRefusal.invalid,
      "That code isn't right. Check it and try again.",
    ),
    (
      WithdrawalCodeRefusal.expired,
      'That code has expired. Ask for a new one.',
    ),
    (
      WithdrawalCodeRefusal.throttled,
      'Too many code requests. Wait a little and try again.',
    ),
  ]) {
    testWidgets('a ${refusal.name} code says so, and keeps the summary', (
      tester,
    ) async {
      final repository = _QuotingRepository(code: _code)..refuseWith = refusal;

      await _pump(tester, repository: repository);
      await _enterAmount(tester, '50');
      await _continueToSummary(tester);
      await _enterCode(tester, '123456');

      await tester.tap(find.text(r'Withdraw $49.00'));
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(find.text('Confirm withdrawal'), findsOneWidget);
    });
  }

  testWidgets('an allowance that is not enforced draws no line at all', (
    tester,
  ) async {
    // The absence of the figures IS the "switched off" signal.
    await _pump(tester);

    expect(find.textContaining('allowance'), findsNothing);
    expect(find.text('Verify identity'), findsNothing);
  });

  testWidgets('the summary promises a free cancel while queued, not that it '
      'cannot be called back', (tester) async {
    await _pump(tester);
    await _enterAmount(tester, '50');
    await _continueToSummary(tester);

    expect(find.byKey(E2eKeys.withdrawConfirm), findsOneWidget);
    expect(
      find.text('While the request is queued, you can cancel it at no cost.'),
      findsOneWidget,
    );
    expect(find.textContaining('cannot be called back'), findsNothing);
  });

  group('the identity check stands in front of the form (EG-843)', () {
    // The default since EG-843: an allowance in force with nothing in it.
    final unverified = _quote.copyWith(
      unverifiedAllowanceUsd: 0,
      unverifiedUsedUsd: 0,
      unverifiedRemainingUsd: 0,
      maxAmountUsd: 0,
    );

    Finder gate(WithdrawalKycGate gate) =>
        find.byKey(E2eKeys.withdrawKycGate(gate.name));

    void expectNoForm() {
      expect(find.byKey(E2eKeys.withdrawAddress), findsNothing);
      expect(find.byKey(E2eKeys.withdrawAmount), findsNothing);
      expect(find.byKey(E2eKeys.withdrawContinue), findsNothing);
    }

    for (final status in [
      WalletVerificationStatus.notStarted,
      WalletVerificationStatus.draft,
    ]) {
      testWidgets('a check ${status.name} shows how to verify, not the form', (
        tester,
      ) async {
        await _pump(
          tester,
          quote: unverified.copyWith(verificationStatus: status),
          isRouted: true,
        );

        expect(gate(.required), findsOneWidget);
        expect(find.text('Verify your identity to withdraw'), findsOneWidget);
        expect(
          find.text(
            "It's a one-time check: a photo of an ID document and a selfie. "
            "Once it passes, we won't ask again.",
          ),
          findsOneWidget,
        );
        expectNoForm();
        expect(find.textContaining('without verifying'), findsNothing);

        await tester.tap(find.byKey(E2eKeys.withdrawKycVerify));
        await tester.pumpAndSettle();

        expect(find.text('identity check page'), findsOneWidget);
      });
    }

    testWidgets('a check in review says so, with the review time, and offers '
        'no form', (tester) async {
      await _pump(
        tester,
        quote: unverified.copyWith(verificationStatus: .inReview),
        standing: _standing(.inReview),
      );

      expect(gate(.inReview), findsOneWidget);
      expect(find.text('Your ID check is in review'), findsOneWidget);
      expect(
        find.text(
          'A person is checking your documents, usually within 24 hours. '
          "Withdrawals open as soon as you're approved.",
        ),
        findsOneWidget,
      );
      expectNoForm();
      expect(find.byKey(E2eKeys.withdrawKycVerify), findsNothing);
    });

    testWidgets('a rejected check explains itself and opens the support '
        'chat', (tester) async {
      final chat = FakeSupportChat();

      await _pump(
        tester,
        quote: unverified.copyWith(verificationStatus: .rejected),
        chat: chat,
      );

      expect(gate(.rejected), findsOneWidget);
      expect(find.text("Your ID check wasn't accepted"), findsOneWidget);
      expect(
        find.text(
          'Withdrawals stay closed until your identity is verified. Our '
          'support team can tell you why and what to send next.',
        ),
        findsOneWidget,
      );
      expectNoForm();

      await tester.tap(find.byKey(E2eKeys.withdrawKycSupport));
      await tester.pumpAndSettle();

      expect(chat.opened, ['Identity check for a withdrawal']);
    });

    testWidgets('a verified account sees the form and no limit line', (
      tester,
    ) async {
      await _pump(
        tester,
        quote: _quote.copyWith(isVerified: true, verificationStatus: .approved),
      );

      expect(find.byKey(E2eKeys.withdrawAddress), findsOneWidget);
      expect(find.byKey(E2eKeys.withdrawContinue), findsOneWidget);
      expect(gate(.required), findsNothing);
      expect(find.textContaining('without verification'), findsNothing);
    });

    testWidgets('a zero allowance never draws the limit line', (tester) async {
      await _pump(tester, quote: unverified);

      expect(gate(.required), findsOneWidget);
      expect(find.textContaining('without verification'), findsNothing);
      expect(find.textContaining('No verification needed'), findsNothing);
    });

    testWidgets('a 403 KYC_IN_REVIEW from the code request switches to the '
        'in-review screen', (tester) async {
      final repository = _QuotingRepository(code: _code)
        ..codeFailure = const WithdrawalKycException(.inReview);

      await _pump(
        tester,
        repository: repository,
        standing: _standing(.inReview),
      );
      await _enterAmount(tester, '50');
      await _continueToSummary(tester);

      expect(gate(.inReview), findsOneWidget);
      expect(find.text('Your ID check is in review'), findsOneWidget);
      expect(find.text('Confirm withdrawal'), findsNothing);
      expect(repository.codesSubmitted, isEmpty);
    });

    testWidgets('a 403 from the filing itself switches to the gate', (
      tester,
    ) async {
      final repository = _QuotingRepository()
        ..kycRefusal = WithdrawalKycGate.required;

      await _pump(tester, repository: repository);
      await _enterAmount(tester, '50');
      await _continueToSummary(tester);
      await tester.tap(find.byKey(E2eKeys.withdrawConfirm));
      await tester.pumpAndSettle();

      expect(gate(.required), findsOneWidget);
      expect(find.text('Confirm withdrawal'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an amount the server refuses for the check switches to the '
        'gate rather than printing the refusal', (tester) async {
      final repository = _QuotingRepository(
        answer: _allowanceQuote.copyWith(
          isValid: false,
          isVerificationRequired: true,
          rejectionCode: 'KYC_REJECTED',
          rejectionReason: 'Your ID check was not accepted',
          verificationStatus: .rejected,
        ),
      );

      await _pump(tester, quote: _allowanceQuote, repository: repository);
      await _enterAmount(tester, '50');
      await _continueToSummary(tester);

      expect(gate(.rejected), findsOneWidget);
      expect(find.text('Your ID check was not accepted'), findsNothing);
    });
  });

  group('a positive no-KYC allowance keeps the form (EG-768)', () {
    testWidgets('past the allowance the button opens the check, and no '
        'withdrawal is filed to wait for it', (tester) async {
      final repository = _QuotingRepository()..filed = _filedWithdrawal;

      await _pump(
        tester,
        quote: _allowanceQuote,
        repository: repository,
        isRouted: true,
      );
      await _enterAmount(tester, '100');
      await _continueToSummary(tester);

      expect(
        find.byKey(E2eKeys.withdrawKycGate(WithdrawalKycGate.required.name)),
        findsOneWidget,
      );
      expect(repository.amountsAsked, isEmpty);
      expect(repository.codesAsked, 0);
      expect(repository.codesSubmitted, isEmpty);
    });

    testWidgets('taking the remainder puts it in the amount field and files '
        'an ordinary withdrawal', (tester) async {
      final repository = _QuotingRepository()..filed = _filedWithdrawal;

      await _pump(
        tester,
        quote: _allowanceQuote,
        repository: repository,
        isRouted: true,
      );
      await _enterAmount(tester, '100');

      expect(find.byKey(E2eKeys.withdrawWithoutVerification), findsOneWidget);
      expect(find.text(r'Withdraw $80.00 without it'), findsOneWidget);

      await tester.tap(find.byKey(E2eKeys.withdrawWithoutVerification));
      await tester.pumpAndSettle();

      expect(find.text('80.00'), findsOneWidget);
      expect(find.byKey(E2eKeys.withdrawWithoutVerification), findsNothing);

      await _continueToSummary(tester);
      await tester.tap(find.byKey(E2eKeys.withdrawConfirm));
      await tester.pumpAndSettle();

      expect(find.text('request 12'), findsOneWidget);
    });
  });

  testWidgets('three cells say where all the money is', (tester) async {
    await _pump(tester);

    expect(find.byType(WalletBucket), findsNWidgets(3));
    expect(find.text('AVAILABLE'), findsOneWidget);
    expect(find.text(r'$482.50'), findsOneWidget);
    expect(find.text('IN ESCROW'), findsOneWidget);
    expect(find.text('PENDING WITHDRAWAL'), findsOneWidget);
  });

  testWidgets('each network row names its fee and payout time', (tester) async {
    await _pump(tester, networks: [..._networks, _tron]);

    expect(find.text(r'fee $1.00 · ~5 min'), findsOneWidget);
    // Unknown payout time (0) is left out rather than invented.
    expect(find.text(r'fee $2.00'), findsOneWidget);
  });

  testWidgets('each network row names its chain beside the standard', (
    tester,
  ) async {
    await _pump(tester, networks: [..._networks, _tron]);

    expect(find.text('ERC-20'), findsOneWidget);
    expect(find.text('Ethereum'), findsOneWidget);
    expect(find.text('TRC-20'), findsOneWidget);
    expect(find.text('Tron'), findsOneWidget);
  });

  testWidgets('Paste fills the address from the clipboard', (tester) async {
    _mockClipboard(
      tester,
      (call) async => <String, dynamic>{'text': '  $_address \n'},
    );

    await _pump(tester);
    await tester.tap(find.byKey(E2eKeys.withdrawPaste));
    await tester.pumpAndSettle();

    expect(find.text(_address), findsOneWidget);
    expect(
      find.text('Address format is valid for Ethereum · ERC-20'),
      findsOneWidget,
    );
  });

  testWidgets('Paste survives a refused clipboard', (tester) async {
    _mockClipboard(tester, (call) async {
      throw PlatformException(code: 'denied');
    });

    await _pump(tester);
    await tester.tap(find.byKey(E2eKeys.withdrawPaste));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(_address), findsNothing);
  });

  testWidgets('asking for more than the balance names the escrow', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '900');

    expect(
      find.text(
        r'$45.00 is staked in games in progress. Whatever comes back is available when they end.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('asking past the daily limit says when it resets', (
    tester,
  ) async {
    await _pump(
      tester,
      quote: _quote.copyWith(dailyResetsAt: DateTime.utc(2026, 10, 16)),
    );
    await _enterAmount(tester, '300');

    expect(find.text('Resets at 00:00 UTC.'), findsOneWidget);
    expect(find.textContaining('raise it'), findsNothing);
  });

  testWidgets('within the allowance the form says how much is left without '
      'verification', (tester) async {
    await _pump(tester, quote: _allowanceQuote);
    await _enterAmount(tester, '50');

    expect(
      find.text(
        r'No verification needed — $80.00 left of the $500.00 you can '
        'withdraw without it.',
      ),
      findsOneWidget,
    );
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('past the allowance the button asks for verification', (
    tester,
  ) async {
    await _pump(tester, quote: _allowanceQuote);
    await _enterAmount(tester, '100');

    expect(
      find.text(
        r'This goes past the $500.00 you can withdraw without verification '
        r'($80.00 left). A one-time identity check lifts that limit.',
      ),
      findsOneWidget,
    );
    expect(find.text('Verify identity to continue'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
    expect(find.textContaining('No verification needed'), findsNothing);
  });

  testWidgets("the form's controls carry their e2e keys", (tester) async {
    await _pump(tester, networks: [..._networks, _tron]);

    expect(find.byKey(E2eKeys.withdrawAddress), findsOneWidget);
    expect(find.byKey(E2eKeys.withdrawAmount), findsOneWidget);
    expect(find.byKey(E2eKeys.withdrawPaste), findsOneWidget);
    expect(find.byKey(E2eKeys.withdrawContinue), findsOneWidget);
    expect(find.byKey(E2eKeys.withdrawNetwork('eth')), findsOneWidget);
    expect(find.byKey(E2eKeys.withdrawNetwork('trx')), findsOneWidget);
  });

  testWidgets('an amount below the minimum cannot be submitted', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '3');

    // A disabled action renders dimmed; the minimum is called out in red.
    final dimmed = tester.widget<Opacity>(
      find
          .ancestor(of: find.text('Continue'), matching: find.byType(Opacity))
          .first,
    );

    expect(dimmed.opacity, lessThan(1));
    expect(find.text(r'Minimum withdrawal $5.00'), findsOneWidget);
  });

  testWidgets('asking for more than the balance says so', (tester) async {
    await _pump(tester);
    await _enterAmount(tester, '900');

    expect(
      find.text("That's more than your available balance."),
      findsOneWidget,
    );
  });

  testWidgets('asking past the daily limit says how much is left', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '300');

    expect(find.textContaining(r'$250.00 left today'), findsOneWidget);
  });

  testWidgets('a switched-off withdrawal service is stated, not hidden', (
    tester,
  ) async {
    await _pump(tester, quote: _quote.copyWith(areWithdrawalsEnabled: false));
    await _enterAmount(tester, '50');

    expect(
      find.text(
        'Withdrawals are paused for now. Your money stays on your balance.',
      ),
      findsOneWidget,
    );
  });
}
