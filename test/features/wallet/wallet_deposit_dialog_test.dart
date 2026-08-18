import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

const _ethOnly = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 3,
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
  confirmationsRequired: 3,
  minDepositUsd: 10,
);

Future<void> _pump(
  WidgetTester tester, {
  required List<WalletNetworkInfo> networks,
  WalletDepositAddress? address,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => networks),
        if (address != null)
          walletDepositAddressProvider(
            address.network,
          ).overrideWith((ref) async => address),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: WalletDepositDialog()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('offers only the networks the backend advertises', (
    tester,
  ) async {
    // Asking for a chain this deployment hasn't enabled is a rejected request,
    // so a disabled chain must not be reachable from the picker at all.
    await _pump(tester, networks: _ethOnly, address: _ethAddress);

    expect(find.text('Ethereum · ERC-20'), findsOneWidget);
    expect(find.text('Tron · TRC-20'), findsNothing);
    expect(find.textContaining(_ethAddress.address), findsOneWidget);
  });

  testWidgets('says deposits are unavailable when no network is enabled', (
    tester,
  ) async {
    await _pump(tester, networks: const []);

    expect(find.text('Deposits are temporarily unavailable.'), findsOneWidget);
    expect(find.text('Ethereum · ERC-20'), findsNothing);
  });
}
