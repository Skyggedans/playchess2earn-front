import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_deposit_limit_panels.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_stake_limit_panels.dart';

/// `rgDate` drops the year when it is the current one, so this reads either
/// "Aug 14" or "Aug 14, 2026" — the part both share is what the test asks for.
final _setAt = DateTime(2026, 8, 14);

Future<void> _pump(WidgetTester tester, Widget panel) async {
  tester.view.physicalSize = const Size(700, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(padding: const EdgeInsets.all(16), child: panel),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  /// `setAt` is mapped end to end on both limits that have one and was read by
  /// no widget at all, so a panel said "you set this limit yourself" without
  /// ever saying when.
  group('the deposit limit panel', () {
    testWidgets('must name the day the limit was set', (tester) async {
      await _pump(
        tester,
        RgDepositReachedPanel(
          capUsd: 200,
          usedUsd: 200,
          resetsAt: DateTime.now().add(const Duration(days: 3)),
          setAt: _setAt,
          onReviewLimits: () {},
        ),
      );

      expect(find.textContaining('Aug 14'), findsOneWidget);
    });

    testWidgets('says nothing when the server sent no date', (tester) async {
      await _pump(
        tester,
        RgDepositReachedPanel(
          capUsd: 200,
          usedUsd: 200,
          resetsAt: DateTime.now().add(const Duration(days: 3)),
          setAt: null,
          onReviewLimits: () {},
        ),
      );

      expect(find.textContaining('Set by you'), findsNothing);
    });
  });

  group('the stake cap notice', () {
    testWidgets('must name the day a cap of one\'s own was set', (
      tester,
    ) async {
      await _pump(
        tester,
        RgStakeCapNotice(
          capUsd: 25,
          setAt: _setAt,
          onUseCap: () {},
          onReviewLimits: () {},
        ),
      );

      expect(find.textContaining('Aug 14'), findsOneWidget);
    });

    /// The platform's cap is set by the account's reputation band and says so —
    /// "isn't yours to change". "Set by you on …" over that would contradict
    /// the sentence above it.
    testWidgets('must never say it about the platform\'s cap', (tester) async {
      await _pump(
        tester,
        RgStakeCapNotice(
          capUsd: 25,
          setAt: _setAt,
          isPlatform: true,
          onUseCap: () {},
          onReviewLimits: () {},
        ),
      );

      expect(find.textContaining('Set by you'), findsNothing);
    });
  });
}
