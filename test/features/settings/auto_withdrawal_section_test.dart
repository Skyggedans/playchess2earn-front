import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/payments_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

const _withHistory = WalletAutoWithdrawal(
  isEnabled: true,
  minThresholdUsd: 5,
  availableAddresses: [
    WalletPayoutAddress(network: .eth, token: .usdt, address: '0xa'),
  ],
  // Deliberately not 100: the deleted stub hardcoded '100' as its threshold
  // text, so a fixture of 100 would pass whether the section reads the
  // provider or is still that stub.
  thresholdUsd: 123.4,
  network: .eth,
  token: .usdt,
  toAddress: '0xa',
);

const _noHistory = WalletAutoWithdrawal(
  isEnabled: false,
  minThresholdUsd: 5,
  availableAddresses: [],
);

// 2.35, deliberately not a round guess like $1 — this only matches the
// section's fee line if the figure actually came from here rather than a
// hardcoded literal.
const _networks = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 3,
    withdrawalFeeUsd: 2.35,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: '',
  ),
];

Future<void> _pump(WidgetTester tester, WalletAutoWithdrawal config) async {
  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletAutoWithdrawalProvider.overrideWith((ref) async => config),
        walletNetworksProvider.overrideWith((ref) async => _networks),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PaymentsSection(onOpenResponsiblePlay: () {}),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the saved instruction is what the section shows', (
    tester,
  ) async {
    // It used to be useState: whatever you set was forgotten on rebuild.
    await _pump(tester, _withHistory);

    expect(find.text('123.40'), findsOneWidget);
    expect(find.textContaining('0xa'), findsWidgets);
  });

  testWidgets('without a settled withdrawal the switch cannot be turned on', (
    tester,
  ) async {
    await _pump(tester, _noHistory);

    final toggle = tester.widget<SettingsToggle>(
      find.byType(SettingsToggle).first,
    );

    expect(toggle.onChanged, isNull);
    expect(find.textContaining('first completed withdrawal'), findsOneWidget);
  });

  testWidgets('the copy promises a request, not a transfer', (tester) async {
    // auto-approve-threshold-usd is 0: every request still waits for a human.
    await _pump(tester, _withHistory);

    expect(find.textContaining('request'), findsWidgets);
    expect(find.textContaining('reviewed before'), findsWidgets);
    // The deleted stub's literal wording — the one substring that would
    // actually reappear if someone reverted this copy.
    expect(find.textContaining('Automatically withdraw'), findsNothing);
  });

  testWidgets(
    'the flat per-filing network fee is named, read from the destination '
    "network's real fee rather than a guess",
    (tester) async {
      // A single toggle tap commits a standing instruction that can fire up
      // to 24 times a day, and the section used to say nothing at all about
      // what each filing costs. $2.35 only appears here if this actually
      // came from walletNetworksProvider for the destination's own network
      // (eth) — a hardcoded "$1" would fail this.
      await _pump(tester, _withHistory);

      expect(find.textContaining('\$2.35'), findsOneWidget);
      expect(find.textContaining('network fee'), findsOneWidget);
    },
  );
}
