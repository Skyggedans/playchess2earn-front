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
    'You stopped sharing your screen, so your game left the lobby. If it had '
    'a stake, the stake is back on your balance.';

const _withdrawnSearch =
    'You stopped sharing your screen, so the search for an opponent stopped.';

const _balance = WalletBalance(
  availableUsd: 25,
  pendingUsd: 0,
  currency: 'USD',
);

/// Mounts the notice the way the shell does — inside a page, under the app's
/// messenger — over a container the test announces through.
///
/// [pending] is announced before the notice mounts, as one is while the shell
/// is behind a full-bleed page or a gate; [isBalanceShown] has the balance
/// read by then, as the header pill reads it.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  void Function()? onBalanceBuilt,
  bool isBalanceShown = false,
  CaptureWithdrawal? pending,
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

  if (isBalanceShown) container.listen(walletBalanceProvider, (_, _) {});

  if (pending != null) _announce(container, pending);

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

  testWidgets('a withdrawal announced while no notice was mounted is said, '
      'and the balance refreshed, once one mounts', (tester) async {
    var builds = 0;
    final container = await _pump(
      tester,
      onBalanceBuilt: () => builds++,
      isBalanceShown: true,
      pending: .lobbyGame,
    );

    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text(_withdrawnGame), findsOneWidget);
    expect(container.read(captureWithdrawnProvider), isNull);
    expect(builds, 2);
  });

  testWidgets('a withdrawal said late does not swallow the next one of its '
      'kind', (tester) async {
    final container = await _pump(tester, pending: .search);

    await tester.pump();

    expect(find.text(_withdrawnSearch), findsOneWidget);

    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text(_withdrawnSearch), findsNothing);

    // Left announced, the old one would make this the same value again, which
    // notifies nobody: no sentence here, and no way home for the search page.
    _announce(container, .search);
    await tester.pump();

    expect(find.text(_withdrawnSearch), findsOneWidget);
  });
}
