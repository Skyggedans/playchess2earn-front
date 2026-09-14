import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/launch_stepper.dart';

import '../../support/pump_at.dart';

/// The seven-dot rail marks the contribution step the way the storyboard
/// does — as the new one, in the brand's own colour.
void main() {
  Color? colorOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

  testWidgets('the contribution step wears the ◆ and the brand accent', (
    tester,
  ) async {
    await pumpAtWidth(
      tester,
      1200,
      const LaunchStepper(current: .brand, accent: '#c9d645'),
    );

    // One ◆ on the whole rail, and it sits by the fourth step.
    expect(find.text('◆'), findsOneWidget);
    expect(
      tester.getCenter(find.text('◆')).dx,
      greaterThan(tester.getCenter(find.text('Prizes')).dx),
    );
    expect(
      tester.getCenter(find.text('◆')).dx,
      lessThan(tester.getCenter(find.text('Rules')).dx),
    );

    final ink = accentInkOn(accentOf('#c9d645'), Palette.navy1);

    expect(colorOf(tester, '◆'), ink);
    expect(colorOf(tester, 'Contribution'), ink);
    // The others keep the rail's own state colours.
    expect(colorOf(tester, 'Rules'), Palette.inkFaint);
    expect(colorOf(tester, 'Brand & budget'), Palette.yellow);
  });

  testWidgets('a dark accent keeps its ring and gets readable ink', (
    tester,
  ) async {
    await pumpAtWidth(
      tester,
      1200,
      const LaunchStepper(current: .sponsorship, accent: '#0e1428'),
    );

    // Current and painted in a navy of its own: the number sits on the
    // accent fill, so it takes whichever ink reads on that fill.
    expect(colorOf(tester, '4'), inkOn(accentOf('#0e1428')));
    expect(colorOf(tester, '◆'), isNot(accentOf('#0e1428')));
  });

  testWidgets('without a brand colour the ◆ is quiet and the rail is its own', (
    tester,
  ) async {
    await pumpAtWidth(tester, 1200, const LaunchStepper(current: .rules));

    expect(colorOf(tester, '◆'), Palette.inkDim);
    expect(colorOf(tester, 'Contribution'), Palette.green);
  });

  testWidgets('a phone drops the labels, not the ◆', (tester) async {
    await pumpAtWidth(
      tester,
      390,
      const LaunchStepper(current: .brand, accent: '#c9d645'),
    );

    expect(find.text('Contribution'), findsNothing);
    expect(find.text('◆'), findsOneWidget);
  });
}
