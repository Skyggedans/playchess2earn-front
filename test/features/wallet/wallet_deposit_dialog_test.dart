import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

import '../../support/fake_support_chat.dart';

const _ethOnly = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 12,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: '',
    withdrawalEtaMinutes: 5,
  ),
];

const _ethNoEta = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 12,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: '',
  ),
];

const _ethAddress = WalletDepositAddress(
  network: .eth,
  address: '0x00000000000000000000000000000000000000ee',
  supportedTokens: [.usdt, .usdc],
  confirmationsRequired: 12,
  minDepositUsd: 10,
);

WalletDepositIntent _intent({
  required WalletDepositIntentState state,
  double expected = 25,
  double received = 0,
  int confirmations = 12,
  List<WalletDeposit> deposits = const [],
  List<WalletDeposit> unmatched = const [],
  double balance = 42.5,
  DateTime? expiresAt,
}) => WalletDepositIntent(
  id: 7,
  network: .eth,
  token: .usdt,
  address: _ethAddress.address,
  expectedAmountUsd: expected,
  receivedAmountUsd: received,
  state: state,
  isRejected: false,
  confirmations: confirmations,
  confirmationsRequired: 12,
  minDepositUsd: 10,
  explorerTxUrl: '',
  expiresAt: expiresAt ?? DateTime.now().add(const Duration(minutes: 29)),
  deposits: deposits,
  unmatchedDeposits: unmatched,
  balanceUsd: balance,
);

const _detected = WalletDeposit(
  network: .eth,
  token: .usdt,
  amount: 25,
  amountUsd: 25,
  status: .detected,
  txHash: '0xa3f89e2c',
  confirmations: 3,
);

Future<void> _pump(
  WidgetTester tester, {
  List<WalletNetworkInfo> networks = _ethOnly,
  WalletDepositIntent? active,

  /// What each poll of the open request answers, read afresh every time —
  /// for a test that watches the request change state.
  WalletDepositIntent Function()? live,

  /// Opens the dialog over a page, as the app does, rather than as the page.
  bool isOverPage = false,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => networks),
        supportChatBridgeProvider.overrideWithValue(_chat),
        walletDepositAddressProvider(
          WalletNetwork.eth,
        ).overrideWith((ref) async => _ethAddress),
        walletActiveDepositIntentsProvider.overrideWith(
          (ref) async => active == null ? const [] : [active],
        ),
        if (active != null)
          walletDepositIntentProvider(
            active.id,
          ).overrideWith((ref) async => live?.call() ?? active),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: isOverPage
              ? const _Page()
              : const Scaffold(body: WalletDepositDialog()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

late FakeSupportChat _chat;

/// A page under the dialog, opening it as soon as it is built.
class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => showDialog<void>(
        context: context,
        builder: (_) => const WalletDepositDialog(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Text('the page under the dialog'));
}

void main() {
  setUp(() => _chat = FakeSupportChat());

  testWidgets('offers only the networks the backend advertises', (
    tester,
  ) async {
    // Asking for a chain this deployment hasn't enabled is a rejected request,
    // so a disabled chain must not be reachable from the picker at all.
    await _pump(tester);

    expect(find.text('ERC-20'), findsOneWidget);
    expect(find.text('TRC-20'), findsNothing);
  });

  testWidgets(
    'each network is a row naming its chain, confirmations and time',
    (tester) async {
      // The fee column of the mockup has no data behind it on a deposit: we
      // take no cut and the chain fee is the sending wallet's, so the row
      // states what the server does know.
      await _pump(tester);

      expect(find.text('ERC-20'), findsOneWidget);
      expect(find.text('Ethereum'), findsOneWidget);
      expect(find.text('12 confirmations · ~5 min'), findsOneWidget);
    },
  );

  testWidgets('says deposits are unavailable when no network is enabled', (
    tester,
  ) async {
    await _pump(tester, networks: const []);

    expect(find.text('Deposits are temporarily unavailable.'), findsOneWidget);
  });

  testWidgets('the amount step credits the full amount, taking no cut', (
    tester,
  ) async {
    // We charge nothing on a deposit -- the chain fee is paid by the sending
    // wallet out of its own balance.
    await _pump(tester);

    expect(find.text(r"You'll be credited"), findsOneWidget);
    expect(find.text(r'$25.00'), findsOneWidget);
  });

  testWidgets('an amount below the minimum cannot open a request', (
    tester,
  ) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextField), '4');
    await tester.pumpAndSettle();

    final dimmed = tester.widget<Opacity>(
      find
          .ancestor(of: find.text('Continue'), matching: find.byType(Opacity))
          .first,
    );

    expect(dimmed.opacity, lessThan(1));
    expect(find.text(r'Minimum deposit $10.00'), findsOneWidget);
  });

  testWidgets(
    'an open request resumes on the waiting step, exact amount and all',
    (tester) async {
      // Reload safety: the step comes from the server's state, not a counter.
      await _pump(tester, active: _intent(state: .awaiting));

      expect(find.text('Send your deposit'), findsOneWidget);
      expect(find.text('Send exactly'), findsOneWidget);
      expect(find.text(r'$25.00'), findsOneWidget);
      expect(find.textContaining(_ethAddress.address), findsOneWidget);
    },
  );

  testWidgets('a transfer in flight shows its confirmations climbing', (
    tester,
  ) async {
    await _pump(
      tester,
      active: _intent(
        state: .detected,
        received: 25,
        confirmations: 3,
        deposits: const [_detected],
      ),
    );

    expect(find.text('Transaction found'), findsOneWidget);
    expect(find.text('3 of 12 confirmations'), findsOneWidget);
  });

  testWidgets(
    'a completed deposit says what was credited and the new balance',
    (tester) async {
      await _pump(tester, active: _intent(state: .matched, received: 25));

      expect(find.text('Deposit confirmed'), findsOneWidget);
      expect(find.text(r'Credited $25.00'), findsOneWidget);
      expect(find.text(r'New balance $42.50'), findsOneWidget);
    },
  );

  testWidgets('an underpayment names what arrived and what is still owed', (
    tester,
  ) async {
    await _pump(
      tester,
      active: _intent(state: .partial, expected: 25, received: 18),
    );

    expect(find.text('Partial amount received'), findsOneWidget);
    expect(find.text(r'$25.00'), findsOneWidget);
    expect(find.text(r'$18.00'), findsOneWidget);
    expect(
      find.textContaining(r'remaining $7.00 to the same address'),
      findsOneWidget,
    );
  });

  testWidgets('an overpayment is credited in full, not treated as a problem', (
    tester,
  ) async {
    await _pump(
      tester,
      active: _intent(state: .overpaid, expected: 25, received: 32),
    );

    expect(find.text('You sent a little extra'), findsOneWidget);
    expect(find.text(r'Credited $32.00'), findsOneWidget);
  });

  testWidgets('an expired request says the address still works', (
    tester,
  ) async {
    // The request lapses; the address is permanent. Saying otherwise would
    // scare people off money that is still perfectly collectable.
    await _pump(tester, active: _intent(state: .expired));

    expect(find.text('This deposit request has expired'), findsOneWidget);
    expect(find.textContaining("Your address hasn't changed"), findsOneWidget);
    expect(find.textContaining(_ethAddress.address), findsOneWidget);
  });

  testWidgets('a rejected transfer states that nothing was debited', (
    tester,
  ) async {
    await _pump(tester, active: _intent(state: .rejected));

    expect(find.text('Transaction rejected'), findsOneWidget);
    expect(
      find.textContaining('nothing was taken from your balance.'),
      findsOneWidget,
    );
  });

  testWidgets('a transfer the request did not expect is still reported', (
    tester,
  ) async {
    // Otherwise the screen sits on "waiting" while the balance visibly rises.
    await _pump(
      tester,
      active: _intent(state: .awaiting, unmatched: const [_detected]),
    );

    expect(
      find.text("A transfer arrived that this request didn't expect"),
      findsOneWidget,
    );
  });

  testWidgets('the confirming step says roughly how long is left', (
    tester,
  ) async {
    // Ethereum settles in ~5 min over 12 confirmations; 9 are still to come,
    // so 5 × 9 / 12 = 3.75, rounded up rather than promising too soon.
    await _pump(
      tester,
      active: _intent(
        state: .detected,
        received: 25,
        confirmations: 3,
        deposits: const [_detected],
      ),
    );

    expect(find.text('≈ 4 min left'), findsOneWidget);
  });

  testWidgets('without a known chain time no estimate is invented', (
    tester,
  ) async {
    await _pump(
      tester,
      networks: _ethNoEta,
      active: _intent(
        state: .detected,
        received: 25,
        confirmations: 3,
        deposits: const [_detected],
      ),
    );

    expect(find.textContaining('min left'), findsNothing);
  });

  testWidgets('the exact amount has its own copy button, copying the number', (
    tester,
  ) async {
    String? copied;

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }

        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pump(tester, active: _intent(state: .awaiting));

    await tester.tap(find.text('Copy amount'));
    await tester.pump();

    // What a wallet's amount field accepts: no currency sign.
    expect(copied, '25.00');
  });

  testWidgets(
    'a deposit watched until it credits says how long confirming took',
    (tester) async {
      var current = _intent(
        state: .detected,
        received: 25,
        confirmations: 3,
        deposits: [
          _detected.copyWith(
            createdAt: DateTime.now().subtract(const Duration(minutes: 6)),
          ),
        ],
      );

      await _pump(tester, active: current, live: () => current);

      current = current.copyWith(
        state: .matched,
        confirmations: 12,
        deposits: [
          current.deposits.first.copyWith(status: .credited, confirmations: 12),
        ],
      );

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text('Deposit confirmed'), findsOneWidget);
      expect(find.textContaining('Confirmed in 6 min'), findsOneWidget);
    },
  );

  testWidgets(
    'a deposit found already credited does not guess how long it took',
    (tester) async {
      // The server keeps no credit time, so a duration is only known when this
      // screen saw the moment itself.
      await _pump(
        tester,
        active: _intent(
          state: .matched,
          received: 25,
          deposits: [
            _detected.copyWith(
              status: .credited,
              createdAt: DateTime.now().subtract(const Duration(hours: 2)),
            ),
          ],
        ),
      );

      expect(find.text('Deposit confirmed'), findsOneWidget);
      expect(find.textContaining('Confirmed in'), findsNothing);
    },
  );

  testWidgets('a rejected transfer offers a way to reach support', (
    tester,
  ) async {
    await _pump(tester, active: _intent(state: .rejected));

    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Contact support'), findsOneWidget);
  });

  testWidgets("contacting support opens the chat under the deposit's number", (
    tester,
  ) async {
    final intent = _intent(state: .rejected);

    await _pump(tester, active: intent);

    await tester.tap(find.text('Contact support'));
    await tester.pump();

    expect(_chat.opened, ['Rejected deposit #${intent.id}']);
  });

  testWidgets('an underpayment offers to send the rest or keep what came', (
    tester,
  ) async {
    await _pump(
      tester,
      active: _intent(state: .partial, expected: 25, received: 18),
    );

    expect(find.text(r'Send the remaining $7.00'), findsOneWidget);
    expect(find.text(r'Keep $18.00'), findsOneWidget);
  });

  testWidgets(
    'sending the rest while the request is open asks for the difference on it',
    (tester) async {
      // A transfer tops the same request up only while its window is open
      // (`CryptoDepositIntentService.attach`), so the pay step comes back with
      // the shortfall instead of the original amount.
      await _pump(
        tester,
        active: _intent(state: .partial, expected: 25, received: 18),
      );

      await tester.tap(find.text(r'Send the remaining $7.00'));
      await tester.pumpAndSettle();

      expect(find.text('Send your deposit'), findsOneWidget);
      expect(find.text('Send exactly'), findsOneWidget);
      expect(find.text(r'$7.00'), findsOneWidget);
    },
  );

  testWidgets(
    'sending the rest after the window closed opens a new request for it',
    (tester) async {
      // Past the window a transfer would attach to nothing, so the rest needs
      // a request of its own, seeded with the difference.
      await _pump(
        tester,
        active: _intent(
          state: .partial,
          expected: 25,
          received: 18,
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      );

      await tester.tap(find.text(r'Send the remaining $7.00'));
      await tester.pumpAndSettle();

      expect(find.text('Add funds'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '7.00',
      );
    },
  );

  // The mockup's `.dep-x`: every step of the deposit modal has a cross in its
  // corner, so leaving never depends on finding the backdrop.
  for (final (step, active) in [
    ('the amount step', null),
    ('an open request', _intent(state: .awaiting)),
  ]) {
    testWidgets('$step closes from its cross', (tester) async {
      await _pump(tester, active: active, isOverPage: true);

      expect(find.byType(WalletDepositDialog), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.byType(WalletDepositDialog), findsNothing);
      expect(find.text('the page under the dialog'), findsOneWidget);
    });
  }
}
