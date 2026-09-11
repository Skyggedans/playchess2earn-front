import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/signed_coin_amount.dart';

Future<void> _pump(
  WidgetTester tester, {
  required double amount,
  Color color = Palette.green,
  bool showPlus = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: darkTheme,
    home: Scaffold(
      body: Center(
        child: SignedCoinAmount(
          amount: amount,
          size: 14,
          color: color,
          showPlus: showPlus,
        ),
      ),
    ),
  ),
);

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  testWidgets('a loss wears a minus and is red whatever colour it was given', (
    tester,
  ) async {
    await _pump(tester, amount: -10, color: Palette.yellow, showPlus: true);

    expect(find.text('−'), findsOneWidget);
    expect(find.text('+'), findsNothing);
    expect(find.text('10'), findsOneWidget);
    expect(_colorOf(tester, '−'), Palette.red);
    expect(_colorOf(tester, '10'), Palette.red);
  });

  testWidgets('a gain asked for its plus gets it in the given colour', (
    tester,
  ) async {
    await _pump(tester, amount: 184, color: Palette.green, showPlus: true);

    expect(find.text('+'), findsOneWidget);
    expect(find.text('−'), findsNothing);
    expect(_colorOf(tester, '+'), Palette.green);
    expect(_colorOf(tester, '184'), Palette.green);
  });

  testWidgets('a gain not asked for its plus carries no sign at all', (
    tester,
  ) async {
    await _pump(tester, amount: 642, color: Palette.yellow);

    expect(find.text('+'), findsNothing);
    expect(find.text('−'), findsNothing);
    expect(_colorOf(tester, '642'), Palette.yellow);
  });

  testWidgets('zero is not a loss: it keeps the plus when one is asked for', (
    tester,
  ) async {
    await _pump(tester, amount: 0, color: Palette.green, showPlus: true);

    expect(find.text('+'), findsOneWidget);
    expect(find.text('−'), findsNothing);
    expect(_colorOf(tester, '0'), Palette.green);
  });

  testWidgets('the digits are the hub\'s: cents dropped, thousands grouped', (
    tester,
  ) async {
    await _pump(tester, amount: -12640.5);

    expect(find.text('−'), findsOneWidget);
    expect(find.text('12,640.50'), findsOneWidget);
  });
}
