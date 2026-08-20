import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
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
    explorerTxUrl: '',
  ),
];

const _address = WalletDepositAddress(
  network: .trx,
  address: 'TXsampleDepositAddress0000000000',
  supportedTokens: [.usdt, .usdc],
  confirmationsRequired: 19,
  minDepositUsd: 10,
);

/// Mounts a page at `/` and the route data's own page at `/wallet/deposit`, so
/// what is under test is the route's presentation, not a hand-built dialog.
Future<void> _pump(WidgetTester tester, {double? amount}) async {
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
            path: 'wallet/deposit',
            // The route data's own page builder — the wiring under test.
            pageBuilder: (context, state) =>
                WalletDepositRoute(amount: amount).buildPage(context, state),
          ),
        ],
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => _networks),
        walletDepositAddressProvider(
          WalletNetwork.trx,
        ).overrideWith((ref) async => _address),
        walletActiveDepositIntentsProvider.overrideWith((ref) async => []),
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

  router.push('/wallet/deposit');

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('/wallet/deposit opens the real deposit flow, not a demo stub', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byType(WalletDepositDialog), findsOneWidget);
    // It opens on the amount step: the flow starts by asking how much.
    expect(find.text('Add funds'), findsOneWidget);
    expect(find.text(r"You'll be credited"), findsOneWidget);
  });

  testWidgets('it draws as a modal over the page it was opened from', (
    tester,
  ) async {
    await _pump(tester);

    // The point of the route being a dialog: nobody leaves what they were doing
    // to top up. The page stays mounted behind a barrier.
    expect(find.text('the page underneath'), findsOneWidget);
    expect(find.byType(ModalBarrier), findsWidgets);
  });

  testWidgets('an amount in the link pre-fills the field', (tester) async {
    await _pump(tester, amount: 12.5);

    expect(find.text('12.50'), findsOneWidget);
    // Not the generic default it would otherwise open on.
    expect(find.text('25'), findsNothing);
  });

  test('the route round-trips the amount through the link', () {
    expect(const WalletDepositRoute().location, '/wallet/deposit');
    expect(
      const WalletDepositRoute(amount: 12.5).location,
      '/wallet/deposit?amount=12.5',
    );
  });
}
