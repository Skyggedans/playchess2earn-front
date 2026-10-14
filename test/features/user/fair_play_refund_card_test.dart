import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/fair_play_refund_card.dart';

Future<void> _pump(WidgetTester tester, FairPlayRefundRow refund) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(body: FairPlayRefundCard(refund: refund)),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('names the money, the rating and the case', (tester) async {
    await _pump(tester, (
      amount: 10.5,
      caseId: 1531,
      ratingRestored: 8,
      paidAt: null,
    ));

    expect(find.text('case #1531'), findsOneWidget);
    expect(
      find.textContaining(r'$10.50 is back on your balance'),
      findsOneWidget,
    );
    expect(find.textContaining('8 rating points'), findsOneWidget);
    expect(find.textContaining('Tribunal archive'), findsOneWidget);
  });

  /// A casual game, or one with no rating history behind it. The money still
  /// moved; claiming a rating change that never happened would not be better
  /// than saying nothing about it.
  testWidgets('claims no rating change when there was none', (tester) async {
    await _pump(tester, (
      amount: 10.5,
      caseId: 1531,
      ratingRestored: null,
      paidAt: null,
    ));

    expect(
      find.textContaining(r'$10.50 is back on your balance'),
      findsOneWidget,
    );
    expect(find.textContaining('rating points'), findsNothing);
  });

  /// "Credited back", never "corrected". rd, volatility, games played and every
  /// game since are untouched — see the backend's `RatingService.adjust`.
  testWidgets('says the points were credited back, not the rating corrected', (
    tester,
  ) async {
    await _pump(tester, (
      amount: 10.5,
      caseId: 1531,
      ratingRestored: 8,
      paidAt: null,
    ));

    expect(find.textContaining('credited back'), findsOneWidget);
    expect(find.textContaining('corrected'), findsNothing);
  });

  /// Nothing here is an action: it all already happened, which is the point.
  testWidgets('asks nothing of the reader', (tester) async {
    await _pump(tester, (
      amount: 10.5,
      caseId: 1531,
      ratingRestored: 8,
      paidAt: null,
    ));

    expect(find.textContaining('nothing is needed from you'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
  });
}
