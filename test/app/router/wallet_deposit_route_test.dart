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
import 'package:playchess2earn/src/features/wallet/integration/pages.dart';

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
  testWidgets('/wallet/deposit opens the real deposit flow, not a demo stub', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final router = GoRouter(
      initialLocation: '/wallet/deposit',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(
          path: '/wallet/deposit',
          // The route data's own builder — the wiring under test.
          builder: (context, state) =>
              const WalletDepositRoute().build(context, state),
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

    expect(find.byType(WalletDepositPage), findsOneWidget);
    // It opens on the amount step: the flow starts by asking how much.
    expect(find.text('Add funds'), findsOneWidget);
    expect(find.text(r"You'll be credited"), findsOneWidget);
  });
}
