import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/danger_section.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// The red card asks for the balance to be withdrawn before the account can
/// close. Asking for it without naming it leaves the player to go and look —
/// and both figures are already on screen, in the header pill.
final _t = AppLocale.en.buildSync().settings.danger;

const _balance = WalletBalance(
  availableUsd: 10,
  pendingUsd: 5,
  currency: 'USD',
  escrowUsd: 5,
  escrowStakeCount: 1,
);

Future<void> _pump(WidgetTester tester, {WalletBalance? balance}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: DangerSection()),
      ),
      GoRoute(
        path: '/:rest',
        builder: (context, state) => const Scaffold(body: Text('elsewhere')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) => balance == null
              // Never answers: the figures are not in yet.
              ? Completer<WalletBalance>().future
              : Future.value(balance),
        ),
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

  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('the card names the balance and what of it is frozen', (
    tester,
  ) async {
    await _pump(tester, balance: _balance);

    expect(
      find.text(
        _t.withdrawFirstDescFrozen(balance: r'$10.00', frozen: r'$5.00'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with nothing staked it names the balance alone', (tester) async {
    await _pump(
      tester,
      balance: _balance.copyWith(
        pendingUsd: 0,
        escrowUsd: 0,
        escrowStakeCount: 0,
      ),
    );

    expect(
      find.text(_t.withdrawFirstDescAmount(balance: r'$10.00')),
      findsOneWidget,
    );
    expect(find.textContaining('frozen'), findsNothing);
  });

  // A figure the page does not have is not a figure: "$0.00" would read as an
  // empty balance and an invitation to close the account.
  testWidgets('without the figures it asks in the plain words', (tester) async {
    await _pump(tester);

    expect(find.text(_t.withdrawFirstDesc), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
  });
}
