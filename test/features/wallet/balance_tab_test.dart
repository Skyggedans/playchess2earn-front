import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/balance_tab.dart';

const _balance = WalletBalance(
  availableUsd: 86.5,
  pendingUsd: 0,
  currency: 'USD',
);

Future<void> _pump(
  WidgetTester tester,
  List<WalletTransaction> transactions,
) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith((ref) async => _balance),
        walletTransactionsProvider.overrideWith((ref) async => transactions),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: BalanceTab(userId: 7)),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  /// The decision screen tells an accused who won their appeal that the money
  /// is back; the ledger is where they check, so it must say the same.
  testWidgets('a clawback returned on appeal is named in the ledger', (
    tester,
  ) async {
    await _pump(tester, [
      WalletTransaction(
        type: .fairPlayClawbackReturn,
        amount: 17,
        balanceAfter: 86.5,
        createdAt: DateTime(2026, 6, 16, 9, 12),
      ),
    ]);

    expect(find.text('Fair play — returned on appeal'), findsOneWidget);
    expect(find.text('Other'), findsNothing);
  });
}
