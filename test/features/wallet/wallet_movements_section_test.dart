import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_movements_section.dart';

const _networks = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 12,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: 'https://etherscan.io/tx/{tx}',
  ),
];

const _pending = WalletDeposit(
  network: .eth,
  token: .usdt,
  amount: 25,
  amountUsd: 25,
  status: .detected,
  txHash: '0xa3f89e2cdeadbeef',
  confirmations: 3,
);

const _credited = WalletDeposit(
  network: .eth,
  token: .usdt,
  amount: 50,
  amountUsd: 50,
  status: .credited,
  txHash: '0xc91a03fe',
  confirmations: 12,
);

const _rejected = WalletWithdrawal(
  id: 7,
  network: .eth,
  token: .usdt,
  toAddress: '0x00c0ffee',
  amount: 40,
  feeUsd: 1,
  totalChargeUsd: 41,
  netAmount: 39,
  feeMode: .added,
  status: .rejected,
  rejectionReason: 'Destination address is on a sanctions list',
);

const _cancelled = WalletWithdrawal(
  id: 9,
  network: .eth,
  token: .usdt,
  toAddress: '0x00c0ffee',
  amount: 40,
  feeUsd: 1,
  totalChargeUsd: 41,
  netAmount: 39,
  feeMode: .added,
  status: .cancelled,
);

const _awaitingKyc = WalletWithdrawal(
  id: 10,
  network: .eth,
  token: .usdt,
  toAddress: '0x00c0ffee',
  amount: 40,
  feeUsd: 1,
  totalChargeUsd: 41,
  netAmount: 39,
  feeMode: .added,
  status: .awaitingKyc,
);

Future<void> _pump(
  WidgetTester tester, {
  List<WalletDeposit> deposits = const [_pending, _credited],
  List<WalletWithdrawal> withdrawals = const [],
  List<WalletNetworkInfo> networks = _networks,
  double width = 1000,
  bool isWithdrawalsFailing = false,
  FileSaver? saver,
  WalletWithdrawalQuote? limits,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => networks),
        walletDepositsProvider.overrideWith((ref) async => deposits),
        walletWithdrawalLimitsProvider.overrideWith((ref) async => limits),
        if (saver != null) fileSaverProvider.overrideWithValue(saver),
        walletWithdrawalsProvider.overrideWith(
          (ref) async =>
              isWithdrawalsFailing ? throw Exception('offline') : withdrawals,
        ),
        walletBalanceProvider.overrideWith(
          (ref) async => const WalletBalance(
            availableUsd: 100,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: WalletMovementsSection()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// The no-amount quote of a player who has withdrawn [used] of a lifetime
/// [allowance] without verifying.
WalletWithdrawalQuote _limits({
  double? allowance = 500,
  double used = 420,
  WalletVerificationStatus status = .notStarted,
}) => WalletWithdrawalQuote(
  network: .eth,
  areWithdrawalsEnabled: true,
  feeUsd: 1,
  minAmountUsd: 5,
  dailyLimitUsd: 1000,
  dailyRemainingUsd: 1000,
  availableUsd: 100,
  maxAmountUsd: 100,
  isValid: true,
  verificationStatus: status,
  unverifiedAllowanceUsd: allowance,
  unverifiedUsedUsd: allowance == null ? null : used,
  unverifiedRemainingUsd: allowance == null ? null : allowance - used,
);

void main() {
  testWidgets('a player without verification sees the no-KYC limit, how much '
      'of it is used and what is left, with a way to verify', (tester) async {
    await _pump(tester, limits: _limits());

    final row = find.byKey(E2eKeys.walletNoKycLimit);

    expect(row, findsOneWidget);
    expect(tester.getSize(row).height, greaterThan(0));
    expect(
      find.descendant(
        of: row,
        matching: find.textContaining(
          r'You can withdraw up to $500 in total without verifying your '
          r'identity — $420 used, $80 left.',
        ),
      ),
      findsOneWidget,
    );

    final verify = find.byKey(E2eKeys.walletNoKycVerify);

    expect(verify, findsOneWidget);
    expect(tester.getSize(verify).height, greaterThan(0));
    expect(
      find.descendant(of: verify, matching: find.text('Verify identity')),
      findsOneWidget,
    );
  });

  testWidgets('a used-up allowance says nothing is left and still offers the '
      'check', (tester) async {
    await _pump(tester, limits: _limits(used: 500));

    expect(find.textContaining(r'$500 used, $0 left.'), findsOneWidget);
    expect(find.byKey(E2eKeys.walletNoKycVerify), findsOneWidget);
  });

  testWidgets('a verified player, or one with no allowance in force, sees no '
      'limit row', (tester) async {
    await _pump(tester, limits: _limits(allowance: null));

    expect(find.byKey(E2eKeys.walletNoKycLimit), findsNothing);
    expect(
      find.textContaining('without verifying your identity'),
      findsNothing,
    );

    await _pump(tester);

    expect(find.byKey(E2eKeys.walletNoKycLimit), findsNothing);
  });

  testWidgets('the default zero allowance has no limit to state (EG-843)', (
    tester,
  ) async {
    await _pump(tester, limits: _limits(allowance: 0, used: 0));

    expect(find.byKey(E2eKeys.walletNoKycLimit), findsNothing);
    expect(
      find.textContaining('without verifying your identity'),
      findsNothing,
    );
  });

  testWidgets('a check already in review is said, not offered again', (
    tester,
  ) async {
    await _pump(tester, limits: _limits(status: .inReview));

    expect(find.byKey(E2eKeys.walletNoKycLimit), findsOneWidget);
    expect(find.byKey(E2eKeys.walletNoKycVerify), findsNothing);
    expect(
      find.textContaining('Your documents are being reviewed'),
      findsOneWidget,
    );
  });

  testWidgets('the wide history names each row\'s type, as the mockup draws', (
    tester,
  ) async {
    await _pump(tester, withdrawals: const [_rejected]);

    expect(find.text('Type'), findsOneWidget);
    expect(find.text('Deposit'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byKey(E2eKeys.walletHistoryWithdrawal(7)),
        matching: find.text('Withdrawal'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a deposit still confirming shows how far along it is', (
    tester,
  ) async {
    // The count was already on the wire and was being dropped on the floor.
    await _pump(tester);

    expect(find.textContaining('3/12'), findsOneWidget);
  });

  testWidgets('a settled deposit counts nothing, it is simply done', (
    tester,
  ) async {
    await _pump(tester, deposits: const [_credited]);

    expect(find.textContaining('/12'), findsNothing);
    expect(find.text('Credited'), findsOneWidget);
  });

  testWidgets('a refused withdrawal says why, not just that it failed', (
    tester,
  ) async {
    // The reason was on the wire and rendered nowhere, so the row read as
    // money disappearing without explanation.
    await _pump(tester, deposits: const [], withdrawals: const [_rejected]);

    expect(find.text('Rejected'), findsOneWidget);
    expect(
      find.text('Destination address is on a sanctions list'),
      findsOneWidget,
    );
  });

  testWidgets('a withdrawal with nothing to explain shows no note', (
    tester,
  ) async {
    await _pump(
      tester,
      deposits: const [],
      withdrawals: const [
        WalletWithdrawal(
          id: 8,
          network: .eth,
          token: .usdt,
          toAddress: '0x00c0ffee',
          amount: 40,
          feeUsd: 1,
          totalChargeUsd: 41,
          netAmount: 39,
          feeMode: .added,
          status: .completed,
        ),
      ],
    );

    expect(find.text('Credited'), findsOneWidget);
    expect(find.textContaining('sanctions'), findsNothing);
  });

  testWidgets('each transaction links out to the explorer', (tester) async {
    await _pump(tester);

    expect(find.text('↗'), findsNWidgets(2));
  });

  testWidgets('no explorer configured means no link, not a dead one', (
    tester,
  ) async {
    await _pump(
      tester,
      networks: const [
        WalletNetworkInfo(
          network: .eth,
          supportedTokens: [.usdt, .usdc],
          confirmationsRequired: 12,
          withdrawalFeeUsd: 1,
          minWithdrawalUsd: 5,
          dailyWithdrawalLimitUsd: 1000,
          explorerTxUrl: '',
        ),
      ],
    );

    expect(find.text('↗'), findsNothing);
  });

  testWidgets('a cancelled withdrawal reads Cancelled by you in a red chip', (
    tester,
  ) async {
    await _pump(tester, deposits: const [], withdrawals: const [_cancelled]);

    expect(find.text('Cancelled by you'), findsOneWidget);

    final row = find.byKey(E2eKeys.walletHistoryWithdrawal(9));

    expect(row, findsOneWidget);

    final label = tester.widget<Text>(
      find.descendant(of: row, matching: find.text('Cancelled by you')),
    );

    expect(label.style?.color, Palette.red);
  });

  testWidgets('a withdrawal waiting for verification says so', (tester) async {
    await _pump(tester, deposits: const [], withdrawals: const [_awaitingKyc]);

    expect(find.text('Waiting for verification'), findsOneWidget);
  });

  testWidgets('a wide history is a table with a header', (tester) async {
    await _pump(tester);

    for (final column in ['Date', 'Network', 'Amount', 'Status', 'Tx']) {
      expect(find.text(column), findsOneWidget);
    }

    expect(find.text('All networks · newest first'), findsOneWidget);
  });

  testWidgets('a phone keeps the history as tiles', (tester) async {
    await _pump(tester, width: 400);

    expect(find.text('Network'), findsNothing);
    expect(find.text('Tx'), findsNothing);
    expect(find.text('Deposit'), findsWidgets);
    expect(find.text('Credited'), findsOneWidget);
  });

  testWidgets('a withdrawal under review reads Manual review, as on its own '
      'screen', (tester) async {
    await _pump(
      tester,
      deposits: const [],
      withdrawals: [
        _cancelled.copyWith(status: .requested, isUnderReview: true),
      ],
    );

    expect(find.text('Manual review'), findsOneWidget);
  });

  testWidgets('a held, a queued and a processing withdrawal read as such', (
    tester,
  ) async {
    await _pump(
      tester,
      deposits: const [],
      withdrawals: [
        _cancelled.copyWith(
          id: 1,
          status: .requested,
          heldUntil: DateTime(2030),
        ),
        _cancelled.copyWith(id: 2, status: .requested),
        _cancelled.copyWith(id: 3, status: .approved),
      ],
    );

    expect(find.text('On hold'), findsOneWidget);
    expect(find.text('Queued'), findsOneWidget);
    expect(find.text('Processing'), findsOneWidget);
  });

  testWidgets('a completed withdrawal reads Credited', (tester) async {
    await _pump(
      tester,
      deposits: const [],
      withdrawals: [_cancelled.copyWith(status: .completed)],
    );

    expect(find.text('Credited'), findsOneWidget);
    expect(find.text('Completed'), findsNothing);
  });

  testWidgets('a transaction shows its short hash and a link, and a row '
      'without one shows a dash', (tester) async {
    await _pump(
      tester,
      deposits: const [],
      withdrawals: [
        _cancelled.copyWith(
          id: 1,
          status: .completed,
          txHash: '0xa3f89e2cdeadbeef1234',
        ),
        _cancelled.copyWith(id: 2),
      ],
    );

    expect(find.text('0xa3f8…1234'), findsOneWidget);
    expect(find.text('↗'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(E2eKeys.walletHistoryWithdrawal(2)),
        matching: find.text('—'),
      ),
      findsWidgets,
    );
    expect(
      find.descendant(
        of: find.byKey(E2eKeys.walletHistoryWithdrawal(2)),
        matching: find.text('↗'),
      ),
      findsNothing,
    );
  });

  testWidgets('a withdrawal row carries a key E2E can find', (tester) async {
    await _pump(tester, deposits: const [], withdrawals: const [_rejected]);

    expect(find.byKey(E2eKeys.walletHistoryWithdrawal(7)), findsOneWidget);
    expect(find.byKey(E2eKeys.walletHistoryWithdrawal(8)), findsNothing);
  });

  /// EG-712: a failed load used to draw an empty history, which tells a
  /// player whose withdrawal is on its way that there is none.
  testWidgets('a history that fails to load says so, not that it is empty', (
    tester,
  ) async {
    await _pump(tester, deposits: const [], isWithdrawalsFailing: true);

    expect(
      find.text("Couldn't load your deposits and withdrawals. Try again."),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No deposits or withdrawals yet'), findsNothing);
  });

  testWidgets('Export CSV saves the history the card shows, one row each', (
    tester,
  ) async {
    final saved = <({String filename, String text, String mimeType})>[];

    await _pump(
      tester,
      deposits: [
        _credited.copyWith(createdAt: DateTime.utc(2026, 6, 12, 14, 2)),
      ],
      withdrawals: [
        _rejected.copyWith(
          createdAt: DateTime.utc(2026, 6, 9, 21, 15),
          rejectionReason: 'Address is on a list, "sanctioned"',
        ),
      ],
      saver:
          ({
            required String filename,
            required String text,
            required String mimeType,
          }) async {
            saved.add((filename: filename, text: text, mimeType: mimeType));
          },
    );

    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();

    expect(saved, hasLength(1));
    expect(saved.single.filename, 'wallet-history.csv');
    expect(saved.single.mimeType, 'text/csv');
    expect(saved.single.text.trimRight().split('\r\n'), [
      'Date,Type,Network,Token,Amount (USD),Status,Tx hash,Note',
      '2026-06-12T14:02:00.000Z,Deposit,ERC-20,USDT,50.00,Credited,'
          '0xc91a03fe,',
      '2026-06-09T21:15:00.000Z,Withdrawal,ERC-20,USDT,-40.00,Rejected,,'
          '"Address is on a list, ""sanctioned"""',
    ]);
  });

  testWidgets('Export CSV follows the filter', (tester) async {
    final saved = <String>[];

    await _pump(
      tester,
      deposits: const [_credited],
      withdrawals: const [_rejected],
      saver:
          ({
            required String filename,
            required String text,
            required String mimeType,
          }) async {
            saved.add(text);
          },
    );

    await tester.tap(find.text('Withdrawals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();

    expect(saved.single, isNot(contains('Deposit,')));
    expect(saved.single, contains('Withdrawal,'));
  });
}
