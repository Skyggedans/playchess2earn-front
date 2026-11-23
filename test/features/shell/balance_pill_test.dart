import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';

const _staked = WalletBalance(
  availableUsd: 42.5,
  pendingUsd: 5,
  escrowUsd: 5,
  escrowStakeCount: 1,
  currency: 'USD',
);

const _clear = WalletBalance(
  availableUsd: 42.5,
  pendingUsd: 0,
  currency: 'USD',
);

/// Pumps the pill on a page and returns the router it navigates with: the
/// amount opens the profile's Wallet tab, so the pill needs one.
Future<GoRouter> _pump(
  WidgetTester tester, {
  WalletBalance? balance,
  Size size = const Size(900, 900),
  Alignment alignment = Alignment.topRight,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: Align(alignment: alignment, child: const BalancePill()),
        ),
      ),
      GoRoute(
        path: '/@me/:tab',
        builder: (_, state) =>
            Scaffold(body: Text('the ${state.pathParameters['tab']} tab')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (balance != null)
          walletBalanceProvider.overrideWith((ref) async => balance),
        walletWithdrawalsProvider.overrideWith((ref) async => []),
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

  return router;
}

void main() {
  testWidgets('the pill shows what can be spent right now', (tester) async {
    await _pump(tester, balance: _staked);

    expect(find.text('42.50'), findsOneWidget);
  });

  testWidgets('money staked in a game is called out on the pill itself', (
    tester,
  ) async {
    // A player who cannot cover a stake should see that their money is in a
    // game rather than missing.
    await _pump(tester, balance: _staked);

    expect(find.text('5.00'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });

  testWidgets('nothing staked means no badge at all', (tester) async {
    await _pump(tester, balance: _clear);

    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  testWidgets('a phone keeps the badge', (tester) async {
    // It used to be dropped below the small-phone rung to save the header,
    // which took the one figure a player who cannot cover a stake most needs
    // and did not save the header. The room is made in `MainScaffold` now
    // (its phone test measures the whole row); the pill only says what is
    // staked.
    await _pump(tester, balance: _staked, size: const Size(390, 844));

    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text('5.00'), findsOneWidget);
    expect(find.text('42.50'), findsOneWidget);
  });

  testWidgets("the amount opens the profile's Wallet tab (EG-813)", (
    tester,
  ) async {
    // The figure answers "how much do I have"; the tab is where all of it is.
    final router = await _pump(tester, balance: _staked);

    await tester.tap(find.text('42.50'));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/@me/wallet');
    expect(find.text('the wallet tab'), findsOneWidget);
    expect(find.byType(BalancePopover), findsNothing);
  });

  testWidgets('the + still opens the popover with both money actions', (
    tester,
  ) async {
    final router = await _pump(tester, balance: _staked);

    expect(find.byType(BalancePopover), findsNothing);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.pump();

    expect(find.byType(BalancePopover), findsOneWidget);
    expect(find.text('Add funds'), findsOneWidget);
    expect(find.text('Withdraw'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/');
  });

  testWidgets('on a phone, with no +, the pill opens the Wallet tab', (
    tester,
  ) async {
    final router = await _pump(
      tester,
      balance: _staked,
      size: const Size(390, 844),
    );

    expect(find.byIcon(Icons.add), findsNothing);

    await tester.tap(find.text('42.50'));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/@me/wallet');
  });

  testWidgets('the popover stays on screen on a narrow window', (tester) async {
    // The popover hangs from the pill's right edge, which on a narrow window
    // is only a popover's width from the left of the screen — unclamped, it
    // drew off it. The narrowest window that still draws the +: a phone has
    // none, and its pill opens the Wallet tab instead.
    const width = Breakpoints.phone + 1;

    await _pump(
      tester,
      balance: _staked,
      size: const Size(width, 844),
      alignment: Alignment.topLeft,
    );

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.pump();

    final popover = tester.getRect(find.byType(BalancePopover));

    expect(popover.left, greaterThanOrEqualTo(0));
    expect(popover.right, lessThanOrEqualTo(width));
  });

  testWidgets('escape closes the popover', (tester) async {
    await _pump(tester, balance: _staked);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.pump();

    expect(find.byType(BalancePopover), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(find.byType(BalancePopover), findsNothing);
  });

  testWidgets('a balance that has not arrived yet reads as a dash', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('—'), findsOneWidget);
  });
}
