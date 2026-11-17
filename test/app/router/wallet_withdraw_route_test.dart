import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

const _networks = [
  WalletNetworkInfo(
    network: .trx,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 19,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: 'https://tronscan.org/#/transaction/{tx}',
  ),
];

const _balance = WalletBalance(
  availableUsd: 482.5,
  pendingUsd: 50,
  escrowUsd: 0,
  pendingWithdrawalUsd: 50,
  pendingWithdrawalCount: 1,
  currency: 'USD',
);

const _quote = WalletWithdrawalQuote(
  network: .trx,
  areWithdrawalsEnabled: true,
  feeUsd: 1,
  minAmountUsd: 5,
  dailyLimitUsd: 1000,
  dailyRemainingUsd: 500,
  availableUsd: 482.5,
  maxAmountUsd: 482.5,
  isValid: true,
);

const _filed = WalletWithdrawal(
  id: 12,
  network: .trx,
  token: .usdt,
  toAddress: 'TQrY8mSomeDestinationAddress0000',
  amount: 50,
  feeUsd: 1,
  totalChargeUsd: 50,
  netAmount: 49,
  feeMode: .deducted,
  status: .processing,
);

/// Mounts a page at `/` plus both withdrawal routes, so what is under test is
/// the route data's own presentation rather than a hand-built dialog.
Future<GoRouter> _pump(
  WidgetTester tester, {
  required String location,
  List<WalletWithdrawal> withdrawals = const [_filed],
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('the page underneath'))),
        routes: [
          GoRoute(
            path: 'wallet/history',
            pageBuilder: (context, state) =>
                const WalletHistoryRoute().buildPage(context, state),
          ),
          GoRoute(
            path: 'wallet/withdraw',
            pageBuilder: (context, state) =>
                const WalletWithdrawRoute().buildPage(context, state),
            routes: [
              GoRoute(
                path: ':id',
                pageBuilder: (context, state) => WalletWithdrawStatusRoute(
                  int.parse(state.pathParameters['id']!),
                ).buildPage(context, state),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => _networks),
        walletBalanceProvider.overrideWith((ref) async => _balance),
        walletWithdrawalsProvider.overrideWith((ref) async => withdrawals),
        walletDepositsProvider.overrideWith((ref) async => const []),
        walletWithdrawalQuoteProvider(
          WalletNetwork.trx,
        ).overrideWith((ref) async => _quote),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  router.push(location);

  await tester.pumpAndSettle();

  return router;
}

/// The routes as the app declares them: siblings of `/` rather than children,
/// so landing on one directly — a link, a reload, the lockout's Withdraw —
/// leaves nothing under the dialog to pop back to.
Future<GoRouter> _land(WidgetTester tester, {required String location}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('the lobby'))),
      ),
      GoRoute(
        path: '/wallet/withdraw',
        pageBuilder: (context, state) =>
            const WalletWithdrawRoute().buildPage(context, state),
      ),
      GoRoute(
        path: '/wallet/withdraw/:id',
        pageBuilder: (context, state) => WalletWithdrawStatusRoute(
          int.parse(state.pathParameters['id']!),
        ).buildPage(context, state),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => _networks),
        walletBalanceProvider.overrideWith((ref) async => _balance),
        walletWithdrawalsProvider.overrideWith((ref) async => [_filed]),
        walletWithdrawalQuoteProvider(
          WalletNetwork.trx,
        ).overrideWith((ref) async => _quote),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return router;
}

void main() {
  testWidgets('/wallet/withdraw opens the real withdrawal form', (
    tester,
  ) async {
    await _pump(tester, location: '/wallet/withdraw');

    expect(find.byType(WalletWithdrawDialog), findsOneWidget);
    expect(find.text('Withdraw funds'), findsOneWidget);
  });

  testWidgets('the form draws over the page it was opened from', (
    tester,
  ) async {
    // The point of the route being a dialog: nobody leaves the lobby to move
    // money. The page stays mounted behind a barrier.
    await _pump(tester, location: '/wallet/withdraw');

    expect(find.text('the page underneath'), findsOneWidget);
    expect(find.byType(ModalBarrier), findsWidgets);
  });

  testWidgets('the form takes its ceiling from the live balance', (
    tester,
  ) async {
    // Nothing is passed in by the route, so a form that did not read the
    // balance itself would open on zero.
    await _pump(tester, location: '/wallet/withdraw');

    expect(find.text('AVAILABLE'), findsOneWidget);
    expect(find.text(r'$482.50'), findsOneWidget);
  });

  testWidgets('/wallet/withdraw/:id opens that request, over the page', (
    tester,
  ) async {
    await _pump(tester, location: '/wallet/withdraw/12');

    expect(find.byType(WalletWithdrawStatusDialog), findsOneWidget);
    expect(find.text(r'Withdrawal $50.00'), findsOneWidget);
    expect(find.text('the page underneath'), findsOneWidget);
  });

  /// Popping the only page off a navigator leaves the router nothing to show.
  /// Landed on directly, closing the form goes to the lobby instead — which,
  /// under a lock, is the lockout again.
  testWidgets('a form landed on directly closes to the lobby', (tester) async {
    await _land(tester, location: '/wallet/withdraw');

    expect(find.text('the lobby'), findsNothing);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(WalletWithdrawDialog), findsNothing);
    expect(find.text('the lobby'), findsOneWidget);
  });

  testWidgets('a request landed on directly closes to the lobby', (
    tester,
  ) async {
    await _land(tester, location: '/wallet/withdraw/12');

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(WalletWithdrawStatusDialog), findsNothing);
    expect(find.text('the lobby'), findsOneWidget);
  });

  testWidgets('/wallet/history opens the wallet history, over the page', (
    tester,
  ) async {
    await _pump(tester, location: '/wallet/history');

    expect(find.byType(WalletHistoryDialog), findsOneWidget);
    expect(find.text('Wallet history'), findsOneWidget);
    expect(find.text('the page underneath'), findsOneWidget);
    expect(find.byType(ModalBarrier), findsWidgets);
  });

  testWidgets('View history on a settled payout swaps the status for the '
      'history modal, still over the page', (tester) async {
    // The mockup's `location.hash = "history"`: one modal replaces the other,
    // rather than the player being taken off to their profile.
    await _pump(
      tester,
      location: '/wallet/withdraw/12',
      withdrawals: [_filed.copyWith(status: .completed)],
    );

    await tester.tap(find.text('View history'));
    await tester.pumpAndSettle();

    expect(find.byType(WalletWithdrawStatusDialog), findsNothing);
    expect(find.byType(WalletHistoryDialog), findsOneWidget);
    expect(find.byKey(E2eKeys.walletHistoryWithdrawal(12)), findsOneWidget);
    expect(find.text('the page underneath'), findsOneWidget);
  });

  test('the routes round-trip through their links', () {
    expect(const WalletHistoryRoute().location, '/wallet/history');
    expect(const WalletWithdrawRoute().location, '/wallet/withdraw');
    expect(const WalletWithdrawStatusRoute(12).location, '/wallet/withdraw/12');
  });
}
