import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/network_mode_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/network_mode.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_network_row.dart';

final _t = AppLocale.en.buildSync().wallet;

Future<void> _pump(
  WidgetTester tester,
  WalletNetworkMode mode,
  Widget child,
) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [walletNetworkModeProvider.overrideWith((ref) async => mode)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          builder: (context, page) => TestMoneyRibbon(child: page!),
          home: Scaffold(body: child),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  group('the test-money ribbon (EG-852)', () {
    testWidgets('a testnet deployment shows it above the page, visibly', (
      tester,
    ) async {
      await _pump(tester, .testnet, const Text('page'));

      expect(find.text(_t.testSite.ribbon), findsOneWidget);
      expect(
        tester.getSize(find.byKey(E2eKeys.testMoneyRibbon)).height,
        greaterThan(0),
      );
      expect(
        tester.getTopLeft(find.byKey(E2eKeys.testMoneyRibbon)).dy,
        lessThan(tester.getTopLeft(find.text('page')).dy),
      );
    });

    testWidgets('a mainnet deployment shows none', (tester) async {
      await _pump(tester, .mainnet, const Text('page'));

      expect(find.byKey(E2eKeys.testMoneyRibbon), findsNothing);
      expect(find.text('page'), findsOneWidget);
    });

    testWidgets('a deployment with crypto off shows none', (tester) async {
      await _pump(tester, .off, const Text('page'));

      expect(find.byKey(E2eKeys.testMoneyRibbon), findsNothing);
      expect(find.text('page'), findsOneWidget);
    });
  });

  group('the network picker names the test chains (EG-852)', () {
    Widget row() => WalletNetworkRow(
      network: .eth,
      detail: '',
      isSelected: true,
      onTap: () {},
    );

    testWidgets('on testnet the chain is Sepolia, marked test', (tester) async {
      await _pump(tester, .testnet, row());

      expect(find.text(_t.networkChainTestnet.eth), findsOneWidget);
      expect(find.text(_t.networkChain.eth), findsNothing);
    });

    testWidgets('on mainnet the chain is plain Ethereum', (tester) async {
      await _pump(tester, .mainnet, row());

      expect(find.text(_t.networkChain.eth), findsOneWidget);
    });
  });
}
