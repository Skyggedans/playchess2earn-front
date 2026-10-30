import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';

/// A route change draws the next page at once, with no transition.
///
/// The product is a browser app, where a link click swaps the page rather than
/// zooming it — and Flutter's defaults did the opposite in a way that was not
/// even consistent: the builder is chosen from the running platform, so the
/// same navigation slid horizontally for a visitor on macOS or iOS and zoomed
/// for one on Linux, Windows or Android. The theme already refuses Material's
/// splash, highlight and hover for the same reason; the page transition is the
/// one flourish that outlived them.
///
/// Both halves of this matter and only one of them is visible, which is why
/// they are asserted apart. The builder has to be registered for EVERY
/// [TargetPlatform]: [MaterialRouteTransitionMixin] reads
/// `pageTransitionsTheme.builders[platform]` and falls back to an *animated*
/// default for any platform the map leaves out, so a missing key is a silent
/// return of the effect on exactly one kind of visitor. And the duration has
/// to be zero rather than merely unused: the route takes its
/// `transitionDuration` from the builder, so a builder that animates nothing
/// over 300 ms still spends 300 ms of frames doing it.
void main() {
  group('the global page transitions theme', () {
    test('names a builder for every platform', () {
      expect(
        darkTheme.pageTransitionsTheme.builders.keys.toSet(),
        TargetPlatform.values.toSet(),
        reason:
            'a platform left out of the map falls back to an animated '
            'Flutter default, so the effect comes back for its visitors alone',
      );
    });

    test('every builder it names is instant', () {
      for (final entry in darkTheme.pageTransitionsTheme.builders.entries) {
        expect(
          entry.value.transitionDuration,
          Duration.zero,
          reason: '${entry.key} spends frames arriving',
        );
        expect(
          entry.value.reverseTransitionDuration,
          Duration.zero,
          reason: '${entry.key} spends frames leaving',
        );
      }
    });

    testWidgets(
      'a push lands the new page on the first frame',
      (tester) async {
        await _pumpFirstPage(tester);
        await tester.tap(find.text(_push));
        await tester.pump();

        expect(find.text(_second), findsOneWidget);

        final route = ModalRoute.of(tester.element(find.text(_second)))!;

        expect(
          route.transitionDuration,
          Duration.zero,
          reason: 'the route takes its duration from the theme builder',
        );
        expect(
          route.animation?.value,
          1.0,
          reason:
              'one frame in, the arrival is already over — there is nothing '
              'left for a fade, a zoom or a slide to interpolate',
        );

        final arrived = tester.getRect(find.text(_second));

        await tester.pumpAndSettle();

        expect(
          tester.getRect(find.text(_second)),
          arrived,
          reason: 'the page does not move or scale after it is drawn',
        );
        expect(
          find.text(_push),
          findsNothing,
          reason:
              'the page left behind is already gone, not still painting under '
              'the new one',
        );
      },
      variant: TargetPlatformVariant.all(),
    );

    testWidgets(
      'a pop restores the page under it on the first frame',
      (tester) async {
        await _pumpFirstPage(tester);
        await tester.tap(find.text(_push));
        await tester.pumpAndSettle();

        final context = tester.element(find.text(_second));

        Navigator.of(context).pop();
        await tester.pump();

        expect(
          find.text(_second),
          findsNothing,
          reason: 'back is instant too — the reverse duration is zero as well',
        );
        expect(find.text(_push), findsOneWidget);
      },
      variant: TargetPlatformVariant.all(),
    );
  });
}

const _push = 'open the board';
const _second = 'the board';

Future<void> _pumpFirstPage(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(theme: darkTheme, home: const _FirstPage()),
  );
}

class _FirstPage extends StatelessWidget {
  const _FirstPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const _SecondPage())),
          child: const Text(_push),
        ),
      ),
    );
  }
}

class _SecondPage extends StatelessWidget {
  const _SecondPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text(_second)));
  }
}
