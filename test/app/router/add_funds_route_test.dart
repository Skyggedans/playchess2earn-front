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

void main() {
  testWidgets('/add-funds opens the wallet deposit dialog, not a demo stub', (
    tester,
  ) async {
    // The QR + address block needs more height than the default 800x600 test
    // window leaves a dialog once its insets are applied.
    await tester.binding.setSurfaceSize(const Size(1000, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final router = GoRouter(
      initialLocation: '/add-funds',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(
          path: '/add-funds',
          // The route data's own page builder — the wiring under test.
          pageBuilder: (context, state) =>
              const AddFundsRoute().buildPage(context, state),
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

    expect(find.byType(WalletDepositDialog), findsOneWidget);
    expect(find.textContaining(_address.address), findsOneWidget);
  });
}
