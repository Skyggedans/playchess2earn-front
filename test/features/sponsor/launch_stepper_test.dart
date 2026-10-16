import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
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

  group('the rail is a way back', () {
    testWidgets('every dot carries its E2E key', (tester) async {
      await pumpAtWidth(tester, 1200, const LaunchStepper(current: .rules));

      for (final number in Iterable<int>.generate(7, (i) => i + 1)) {
        expect(find.byKey(E2eKeys.launchRailStep(number)), findsOneWidget);
      }

      expect(
        E2eKeys.launchRailStep(3),
        const ValueKey<String>('launch-rail-step-3'),
      );
    });

    testWidgets('a passed dot reports its step when tapped', (tester) async {
      final taps = <LaunchStep>[];

      await pumpAtWidth(
        tester,
        1200,
        LaunchStepper(current: .rules, onStepTap: taps.add),
      );

      await tester.tap(find.byKey(E2eKeys.launchRailStep(3)));
      await tester.tap(find.byKey(E2eKeys.launchRailStep(2)));

      expect(taps, [LaunchStep.prizes, LaunchStep.format]);
    });

    testWidgets('the current dot and the future ones stay inert', (
      tester,
    ) async {
      final taps = <LaunchStep>[];

      await pumpAtWidth(
        tester,
        1200,
        LaunchStepper(current: .rules, onStepTap: taps.add),
      );

      for (final number in [5, 6, 7]) {
        await tester.tap(
          find.byKey(E2eKeys.launchRailStep(number)),
          warnIfMissed: false,
        );
      }

      expect(taps, isEmpty);
    });

    testWidgets('without a handler even a passed dot is inert', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpAtWidth(tester, 1200, const LaunchStepper(current: .rules));

      expect(
        tester.getSemantics(find.byKey(E2eKeys.launchRailStep(3))),
        isNot(matchesSemantics(isButton: true)),
      );

      handle.dispose();
    });

    testWidgets('each dot says its number, name and state', (tester) async {
      final handle = tester.ensureSemantics();

      // A phone drops the visible labels; the spoken one stays.
      await pumpAtWidth(
        tester,
        390,
        LaunchStepper(current: .rules, onStepTap: (_) {}),
      );

      SemanticsNode node(int number) =>
          tester.getSemantics(find.byKey(E2eKeys.launchRailStep(number)));

      expect(node(3).label, 'Step 3 of 7: Prizes, done');
      expect(node(5).label, 'Step 5 of 7: Rules, current');
      expect(node(7).label, 'Step 7 of 7: Live, upcoming');
      expect(node(3), matchesSemantics(isButton: true, hasTapAction: true));
      expect(node(5), isNot(matchesSemantics(isButton: true)));

      handle.dispose();
    });
  });
}
