import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/boost_quote.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';

BoostQuote _quote(BoostTier tier, {required double cost}) => (
  tier: tier,
  targetPosition: tier == .surface ? 3 : 1,
  cost: cost,
  headroom: tier == .spotlight ? 10 : 0,
  unavailable: null,
);

BoostQuote _unavailable(BoostTier tier, BoostUnavailable reason) => (
  tier: tier,
  targetPosition: tier == .surface ? 3 : 1,
  cost: 0,
  headroom: 0,
  unavailable: reason,
);

Future<void> _pump(
  WidgetTester tester, {
  required List<BoostQuote> quotes,
  required double balance,
  VoidCallback? onClose,
  ValueChanged<double>? onConfirm,
  ValueChanged<double?>? onAddFunds,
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
              quotes: quotes,
              position: 9,
              total: 45,
              sortLabel: 'Last update',
              balance: balance,
              onClose: onClose ?? () {},
              onConfirm: onConfirm ?? (_) {},
              onAddFunds: onAddFunds ?? (_) {},
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  final boost = t.lobby.boost;

  testWidgets('confirms the quoted amount, not a fixed tier price', (
    tester,
  ) async {
    double? confirmed;

    await _pump(
      tester,
      quotes: [_quote(.surface, cost: 11), _quote(.front, cost: 29)],
      balance: 100,
      onConfirm: (amount) => confirmed = amount,
    );

    await tester.tap(find.byType(GoldButton));
    await tester.pump();

    // "Front of the list" is the default selection.
    expect(confirmed, 29);
  });

  testWidgets('confirms the selected tier price after switching tiers', (
    tester,
  ) async {
    double? confirmed;

    await _pump(
      tester,
      quotes: [_quote(.surface, cost: 11), _quote(.front, cost: 29)],
      balance: 100,
      onConfirm: (amount) => confirmed = amount,
    );

    await tester.tap(find.text(boost.tierSurfaceName));
    await tester.pump();

    await tester.tap(find.byType(GoldButton));
    await tester.pump();

    expect(confirmed, 11);
  });

  testWidgets('a short balance offers add-funds AND a way out', (tester) async {
    // The panel used to replace both buttons with a dead-onPressed "Add funds",
    // leaving no way to close it.
    double? shortfall;
    var didAddFunds = false;
    var didClose = false;

    await _pump(
      tester,
      quotes: [_quote(.front, cost: 29)],
      balance: 4,
      onClose: () => didClose = true,
      onAddFunds: (missing) {
        didAddFunds = true;
        shortfall = missing;
      },
    );

    expect(find.byType(GoldButton), findsNothing);

    await tester.tap(find.text(t.lobby.balanceCard.addFunds));
    await tester.pump();

    expect(didAddFunds, isTrue);
    // It asks the deposit for exactly what is missing, not a generic top-up:
    // a 29 boost against a balance of 4.
    expect(shortfall, 25);

    await tester.tap(find.text(t.common.cancel));
    await tester.pump();

    expect(didClose, isTrue);
  });

  testWidgets('a game already at the top is told so, with nothing to buy', (
    tester,
  ) async {
    await _pump(
      tester,
      quotes: [
        _unavailable(.surface, .alreadyAtOrAbove),
        _unavailable(.front, .alreadyAtOrAbove),
      ],
      balance: 100,
    );

    expect(find.text(boost.topAlready), findsOneWidget);
    expect(find.byType(GoldButton), findsNothing);
    expect(find.text(t.common.close), findsOneWidget);
  });

  testWidgets('a game far down the list is not told it is at the top', (
    tester,
  ) async {
    // The contradiction this panel used to print: the subtitle above says the
    // game sits at #9 of 45, and the body said there was nothing above it to
    // outbid — because "already at the top" and "we could not find the row
    // holding that place" were the same value.
    await _pump(
      tester,
      quotes: [
        _unavailable(.surface, .noRowHoldsThatPlace),
        _unavailable(.front, .noRowHoldsThatPlace),
      ],
      balance: 100,
    );

    expect(find.text(boost.cannotPrice), findsOneWidget);
    expect(find.text(boost.topAlready), findsNothing);
  });

  /// The default offer set: a surface and a front tier, priced apart.
  List<BoostQuote> defaultQuotes() => [
    _quote(.surface, cost: 11),
    _quote(.front, cost: 29),
  ];

  testWidgets('the explainer names the ordering actually in effect', (
    tester,
  ) async {
    // The mockup's copy says "sorted by newest first". This lobby ranks boosted
    // games first and orders the rest by whatever the pill says, so borrowing
    // the sentence would have been describing a different product.
    await _pump(tester, quotes: defaultQuotes(), balance: 100);

    expect(
      find.text(boost.sub(sort: 'last update', pos: 9, total: 45)),
      findsOneWidget,
    );
  });

  testWidgets('it says the auction is an auction', (tester) async {
    await _pump(tester, quotes: defaultQuotes(), balance: 100);

    expect(find.text(boost.note), findsOneWidget);
  });

  testWidgets('it says what leaves the balance and what is left', (
    tester,
  ) async {
    await _pump(tester, quotes: defaultQuotes(), balance: 100);

    expect(find.text(boost.payLine), findsOneWidget);
    expect(find.text(boost.balanceAfter), findsOneWidget);
  });

  testWidgets('a shortfall is said in words, not implied by a button', (
    tester,
  ) async {
    await _pump(tester, quotes: defaultQuotes(), balance: 1);

    expect(find.text(boost.insufficient), findsOneWidget);
    expect(find.text(t.lobby.balanceCard.addFunds), findsOneWidget);
    // And the confirm is gone: there is nothing to confirm.
    expect(find.byType(GoldButton), findsNothing);
  });

  testWidgets('with nothing to buy there is no pay line to show', (
    tester,
  ) async {
    await _pump(tester, quotes: const [], balance: 100);

    expect(find.text(boost.topAlready), findsOneWidget);
    expect(find.text(boost.payLine), findsNothing);
    expect(find.text(boost.note), findsNothing);
  });
}
