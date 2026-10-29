import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_exclude_dialog.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_timeout_dialog.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// Pumps [child] as a page, so the dialogs can be driven exactly as they are.
///
/// [balance] null means the balance is not known — a read still in flight or
/// one that failed. It is a future that never completes rather than an error,
/// because Riverpod 3 retries a rejected provider and a one-shot failure
/// settles into data.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  WalletBalance? balance,
}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) => balance == null
              ? Completer<WalletBalance>().future
              : Future.value(balance),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// Whether the confirm button actually does anything when tapped — the only
/// question worth asking about a two-lock gate.
bool _isConfirmLive(WidgetTester tester, String label) {
  final button = find.widgetWithText(GestureDetector, label);

  if (button.evaluate().isEmpty) return false;

  return tester.widget<GestureDetector>(button).onTap != null;
}

void main() {
  group('the timeout dialog', () {
    testWidgets('will not confirm until the consequence is acknowledged', (
      tester,
    ) async {
      var result = false;

      await _pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result =
                  await showDialog<bool>(
                    context: context,
                    builder: (_) => const RgTimeoutDialog(days: 7),
                  ) ??
                  false;
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start the 7 days timeout'));
      await tester.pumpAndSettle();

      // Still open, because nothing has been acknowledged yet.
      expect(find.byType(RgTimeoutDialog), findsOneWidget);
      expect(result, isFalse);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start the 7 days timeout'));
      await tester.pumpAndSettle();

      expect(find.byType(RgTimeoutDialog), findsNothing);
      expect(result, isTrue);
    });

    testWidgets('says plainly that it cannot be ended early', (tester) async {
      await _pump(tester, const RgTimeoutDialog(days: 30));

      expect(find.textContaining("can't be ended early"), findsOneWidget);
      expect(find.textContaining('Withdrawals stay open'), findsOneWidget);
    });
  });

  group('the self-exclusion dialog', () {
    testWidgets('stays shut until both the box and the word agree', (
      tester,
    ) async {
      await _pump(tester, const RgExcludeDialog(months: 6));

      const label = 'Self-exclude for 6 months';

      expect(_isConfirmLive(tester, label), isFalse);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      expect(_isConfirmLive(tester, label), isFalse);

      await tester.enterText(find.byType(TextField), 'EXCLUDE');
      await tester.pumpAndSettle();

      expect(_isConfirmLive(tester, label), isTrue);
    });

    testWidgets('the typed word is not case-sensitive', (tester) async {
      await _pump(tester, const RgExcludeDialog(months: 6));

      await tester.tap(find.byType(Checkbox));
      await tester.enterText(find.byType(TextField), '  exclude ');
      await tester.pumpAndSettle();

      expect(_isConfirmLive(tester, 'Self-exclude for 6 months'), isTrue);
    });

    testWidgets('the wrong word never arms it', (tester) async {
      await _pump(tester, const RgExcludeDialog(months: 6));

      await tester.tap(find.byType(Checkbox));
      await tester.enterText(find.byType(TextField), 'EXCLUD');
      await tester.pumpAndSettle();

      expect(_isConfirmLive(tester, 'Self-exclude for 6 months'), isFalse);
    });

    testWidgets('a permanent exclusion drops the coming-back promise', (
      tester,
    ) async {
      await _pump(tester, const RgExcludeDialog(months: null));

      expect(find.text('Self-exclude permanently?'), findsOneWidget);
      expect(find.textContaining('Coming back:'), findsNothing);
      expect(find.textContaining('never ends'), findsOneWidget);
    });

    testWidgets('the way out is offered, and reported separately', (
      tester,
    ) async {
      RgExcludeResult? result;

      await _pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDialog<RgExcludeResult>(
                context: context,
                builder: (_) => const RgExcludeDialog(months: 6),
              );
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('A 30-day timeout'));
      await tester.pumpAndSettle();

      expect(result, RgExcludeResult.switchToTimeout);
    });

    /// The dialog promised "your balance is returned, not trapped" and named
    /// no figure at all, on the one action the app cannot undo — while the
    /// panel shown after the exclusion already named one.
    testWidgets('must name the spendable balance', (tester) async {
      await _pump(
        tester,
        const RgExcludeDialog(months: 6),
        balance: const WalletBalance(
          availableUsd: 10,
          pendingUsd: 0,
          currency: 'USD',
        ),
      );

      expect(find.textContaining(r'$10'), findsOneWidget);
    });

    testWidgets('must name the frozen stake and the games holding it', (
      tester,
    ) async {
      await _pump(
        tester,
        const RgExcludeDialog(months: 6),
        balance: const WalletBalance(
          availableUsd: 10,
          pendingUsd: 5.5,
          currency: 'USD',
          escrowUsd: 5.5,
          escrowStakeCount: 2,
        ),
      );

      // `$5.5`, not `$5.50`: every figure on the responsible-play surfaces
      // goes through `rgAmount`, which prints only the decimals it needs.
      expect(find.textContaining(r'$5.5'), findsOneWidget);
      expect(find.textContaining('2 unfinished games'), findsOneWidget);
    });

    testWidgets('says nothing about a stake when nothing is held', (
      tester,
    ) async {
      await _pump(
        tester,
        const RgExcludeDialog(months: 6),
        balance: const WalletBalance(
          availableUsd: 10,
          pendingUsd: 0,
          currency: 'USD',
        ),
      );

      expect(find.textContaining('unfinished game'), findsNothing);
    });

    /// A balance the client could not read must not take the dialog with it:
    /// the figures are an improvement on the copy, not a precondition for
    /// stopping.
    testWidgets('a balance it could not read leaves the dialog usable', (
      tester,
    ) async {
      await _pump(tester, const RgExcludeDialog(months: 6));

      expect(find.textContaining(r'$'), findsNothing);

      await tester.tap(find.byType(Checkbox));
      await tester.enterText(find.byType(TextField), 'EXCLUDE');
      await tester.pumpAndSettle();

      expect(_isConfirmLive(tester, 'Self-exclude for 6 months'), isTrue);
    });
  });
}
