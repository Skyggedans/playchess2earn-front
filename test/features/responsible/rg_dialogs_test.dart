import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_exclude_dialog.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_timeout_dialog.dart';

/// Pumps [child] as a page, so the dialogs can be driven exactly as they are.
Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(body: child),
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
  });
}
