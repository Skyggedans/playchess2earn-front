import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _withdrawnGame =
    'You stopped sharing your screen, so your game left the lobby and any '
    'stake is back in your balance.';

const _withdrawnSearch =
    'You stopped sharing your screen, so your search was stopped.';

const _balance = WalletBalance(
  availableUsd: 25,
  pendingUsd: 0,
  currency: 'USD',
);

/// Mounts the notice the way the shell does — inside a page, under the app's
/// messenger — over a container the test announces through.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  void Function()? onBalanceBuilt,
}) async {
  final container = ProviderContainer(
    overrides: [
      walletBalanceProvider.overrideWith((ref) async {
        onBalanceBuilt?.call();

        return _balance;
      }),
    ],
  );

  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: CaptureWithdrawnNotice()),
        ),
      ),
    ),
  );

  return container;
}

void _announce(ProviderContainer container, CaptureWithdrawal withdrawal) =>
    container.read(captureWithdrawnProvider.notifier).announce(withdrawal);

void main() {
  testWidgets('a withdrawn lobby game is announced once and the notice '
      'cleared', (tester) async {
    final container = await _pump(tester);

    expect(find.text(_withdrawnGame), findsNothing);

    _announce(container, .lobbyGame);
    await tester.pump();

    expect(find.text(_withdrawnGame), findsOneWidget);
    expect(container.read(captureWithdrawnProvider), isNull);

    // Once: the toast runs its course and nothing raises it again. Its timer
    // starts only when it has finished sliding in.
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text(_withdrawnGame), findsNothing);
  });

  testWidgets('a stopped search is announced in its own words', (tester) async {
    final container = await _pump(tester);

    _announce(container, .search);
    await tester.pump();

    expect(find.text(_withdrawnSearch), findsOneWidget);
    expect(find.text(_withdrawnGame), findsNothing);
    expect(container.read(captureWithdrawnProvider), isNull);
  });

  testWidgets('a withdrawn lobby game refreshes the balance', (tester) async {
    var builds = 0;
    final container = await _pump(tester, onBalanceBuilt: () => builds++);

    // The header pill's read: a balance somebody is showing.
    container.listen(walletBalanceProvider, (_, _) {});
    await tester.pump(const Duration(milliseconds: 16));

    expect(builds, 1);

    // A search stakes nothing, so there is nothing to refresh.
    _announce(container, .search);
    await tester.pump(const Duration(milliseconds: 16));

    expect(builds, 1);

    // The cancel refunded the stake: the pill must not keep the old figure.
    _announce(container, .lobbyGame);
    await tester.pump(const Duration(milliseconds: 16));

    expect(builds, 2);
  });
}
