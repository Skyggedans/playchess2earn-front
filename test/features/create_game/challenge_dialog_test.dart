import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/dialogs/challenge_dialog.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

Future<void> _pump(WidgetTester tester, double availableUsd) async {
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        walletBalanceProvider.overrideWith(
          (ref) => WalletBalance(
            availableUsd: availableUsd,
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
          home: const Scaffold(body: ChallengeDialog(nickname: 'opponent')),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('shows the real wallet balance, not the old hardcoded stub', (
    tester,
  ) async {
    await _pump(tester, 777);

    // The stake summary renders the balance the provider yields; the previous
    // stub always showed 10.00 regardless of the real balance.
    expect(find.text('777.00'), findsOneWidget);
    expect(find.text('10.00'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
