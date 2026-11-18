import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/boost_quote.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';

/// EG-772: the Boost panel read a balance still on its way as zero, so every
/// tier was "Not enough funds" with Add funds until the wallet answered.
const BoostQuote _front = (
  tier: .front,
  targetPosition: 1,
  cost: 29,
  headroom: 0,
  unavailable: null,
);

Future<void> _pump(
  WidgetTester tester, {
  required double? balance,
  VoidCallback? onRetryBalance,
  ValueChanged<double>? onConfirm,
}) async {
  tester.view.physicalSize = const Size(900, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BoostPanel(
              quotes: const [_front],
              position: 9,
              total: 45,
              sortLabel: 'Last update',
              balance: balance,
              onRetryBalance: onRetryBalance,
              onClose: () {},
              onConfirm: onConfirm ?? (_) {},
              onAddFunds: (_) {},
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

final _confirmSpinner = find.descendant(
  of: find.byType(GoldButton),
  matching: find.byType(CircularProgressIndicator),
);

bool _isConfirmLive(WidgetTester tester) =>
    tester
        .widget<GestureDetector>(
          find
              .descendant(
                of: find.byType(GoldButton),
                matching: find.byType(GestureDetector),
              )
              .first,
        )
        .onTap !=
    null;

void main() {
  final boost = t.lobby.boost;

  testWidgets(
    'a balance still on its way is no shortfall: the boost waits on a small '
    'spinner',
    (tester) async {
      await _pump(tester, balance: null);

      expect(find.text(boost.insufficient), findsNothing);
      expect(find.byType(BlueButton), findsNothing);
      expect(_confirmSpinner, findsOneWidget);

      final size = tester.getSize(_confirmSpinner);

      expect(size.width, size.height);
      expect(size.width, lessThanOrEqualTo(24));
      expect(_isConfirmLive(tester), isFalse);
    },
  );

  testWidgets(
    'a balance that could not be read says so with Try again and judges no '
    'shortfall',
    (tester) async {
      var retries = 0;

      await _pump(tester, balance: null, onRetryBalance: () => retries++);

      expect(find.text(boost.balanceFailed), findsOneWidget);
      expect(find.text(boost.insufficient), findsNothing);
      expect(find.byType(BlueButton), findsNothing);
      expect(_confirmSpinner, findsNothing);
      expect(_isConfirmLive(tester), isFalse);

      await tester.tap(find.text(t.lobby.board.retry));
      await tester.pump();

      expect(retries, 1);
    },
  );

  testWidgets('a known balance that covers the boost confirms it', (
    tester,
  ) async {
    double? confirmed;

    await _pump(tester, balance: 100, onConfirm: (cost) => confirmed = cost);

    expect(_confirmSpinner, findsNothing);

    await tester.tap(find.byType(GoldButton));

    expect(confirmed, 29);
  });
}
