import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/fair_play_refund_card.dart';

const FairPlayRefundRow _refund = (
  amount: 10.5,
  caseId: 1531,
  ratingRestored: 8,
  paidAt: null,
);

/// The card behind a real router: its archive link navigates.
Future<void> _pump(WidgetTester tester, FairPlayRefundRow refund) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(body: FairPlayRefundCard(refund: refund)),
      ),
      GoRoute(
        path: '/@me/:tab',
        builder: (_, state) => Text('my ${state.pathParameters['tab']} tab'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp.router(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        routerConfig: router,
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('names the money, the rating and the case', (tester) async {
    await _pump(tester, _refund);

    expect(find.text('case #1531'), findsOneWidget);
    expect(
      find.textContaining(r'$10.50 is back on your balance'),
      findsOneWidget,
    );
    expect(find.textContaining('8 rating points'), findsOneWidget);
    expect(find.text('in the public archive →'), findsOneWidget);
  });

  /// The money arrives weeks after a game written off; the moment it landed
  /// is what ties the card to the balance that changed.
  testWidgets('says when the money landed', (tester) async {
    await _pump(tester, (
      amount: 10.5,
      caseId: 1531,
      ratingRestored: 8,
      paidAt: DateTime(2026, 6, 16, 9, 12),
    ));

    expect(find.text('Jun 16, 09:12'), findsOneWidget);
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
    await _pump(tester, _refund);

    expect(find.textContaining('credited back'), findsOneWidget);
    expect(find.textContaining('corrected'), findsNothing);
  });

  /// The verdict is public, and the card says where: the reader's own
  /// Tribunal tab, with every reviewer's vote and reason.
  testWidgets('the archive link opens the Tribunal tab', (tester) async {
    await _pump(tester, _refund);

    await tester.tap(find.byKey(E2eKeys.fairPlayRefundArchive));
    await tester.pumpAndSettle();

    expect(find.text('my tribunal tab'), findsOneWidget);
  });

  /// Everything on the card already happened, which is the point: no form, no
  /// ticket, no button. The one link only shows the verdict, so it is a link
  /// in the line that names it, never a button asking for something.
  testWidgets('asks nothing of the reader', (tester) async {
    await _pump(tester, _refund);

    expect(
      find.textContaining('you don\'t need to do anything'),
      findsOneWidget,
    );
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
  });
}
