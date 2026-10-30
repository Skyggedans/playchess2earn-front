import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/widgets/h_strip.dart';

import '../../support/pump_at.dart';

/// A strip of ten 100px items in a 300px box: 1000px of content over a 300px
/// viewport, so 700px of it is past the right edge on the first frame.
const double _itemWidth = 100;
const double _stripWidth = 300;

List<Widget> _items(int count) => List.generate(
  count,
  (i) => SizedBox(width: _itemWidth, height: 40, child: Text('item $i')),
);

Future<void> _pump(
  WidgetTester tester, {
  int count = 10,
  int? selected,
  double width = _stripWidth,
}) => pumpAtWidth(
  tester,
  900,
  // This file measures the strip's own arithmetic, not what a device of some
  // width gets, so it is handed logical pixels directly.
  isScaled: false,
  SingleChildScrollView(
    child: Column(
      children: [
        const SizedBox(height: 800),
        Align(
          child: SizedBox(
            width: width,
            child: HStrip(selected: selected, children: _items(count)),
          ),
        ),
        const SizedBox(height: 800),
      ],
    ),
  ),
);

ScrollPosition _strip(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(
        of: find.byType(HStrip),
        matching: find.byType(Scrollable),
      ),
    )
    .position;

/// The vertical page the strip sits on — the scrollable the wheel reaches when
/// the strip does not want it.
ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

/// A mouse wheel turned over the strip: a vertical delta and nothing else,
/// which is all a wheel without a horizontal tilt can send.
Future<void> _wheel(WidgetTester tester, double dy) async {
  final pointer = TestPointer(1, PointerDeviceKind.mouse);
  final at = tester.getCenter(find.byType(HStrip));

  await tester.sendEventToBinding(pointer.hover(at));
  await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));

  await tester.pumpAndSettle();
}

/// Connects a mouse without turning its wheel — what the hover-only controls
/// are gated on.
Future<void> _connectMouse(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);

  await mouse.addPointer(location: tester.getCenter(find.byType(HStrip)));

  addTearDown(mouse.removePointer);

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a plain vertical wheel scrolls the strip sideways', (
    tester,
  ) async {
    // Flutter feeds a horizontal Scrollable only `scrollDelta.dx`, and a wheel
    // without a horizontal tilt sends none — so a strip that does not map the
    // vertical delta itself cannot be scrolled by a mouse at all, and the page
    // behind it moves instead.
    await _pump(tester);

    expect(_strip(tester).pixels, 0);

    await _wheel(tester, 120);

    expect(_strip(tester).pixels, 120);
    expect(_page(tester).pixels, 0);
  });

  testWidgets('at the end of its travel the strip hands the wheel back', (
    tester,
  ) async {
    await _pump(tester);

    _strip(tester).jumpTo(_strip(tester).maxScrollExtent);

    await tester.pumpAndSettle();

    await _wheel(tester, 120);

    // Nowhere left to go sideways: the page scrolls, the way it would if the
    // strip were not there.
    expect(_strip(tester).pixels, _strip(tester).maxScrollExtent);
    expect(_page(tester).pixels, greaterThan(0));
  });

  testWidgets('a mouse can drag the strip', (tester) async {
    // The default `dragDevices` is the touch-like set, which does not include
    // the mouse, so the strip could not be dragged on a desktop either.
    await _pump(tester);

    await tester.dragFrom(
      tester.getCenter(find.byType(HStrip)),
      const Offset(-150, 0),
      kind: PointerDeviceKind.mouse,
    );

    await tester.pumpAndSettle();

    expect(_strip(tester).pixels, greaterThan(0));
  });

  testWidgets('each edge with more past it offers a way there', (tester) async {
    await _pump(tester);

    await _connectMouse(tester);

    // Resting at the start: everything is to the right.
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);

    _strip(tester).jumpTo(300);

    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    _strip(tester).jumpTo(_strip(tester).maxScrollExtent);

    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_right), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
  });

  testWidgets('a host that cannot hover is offered no arrows', (tester) async {
    // Touch never fires `onEnter`, so an arrow revealed on hover would be a
    // control a phone can never bring out — and the strip is swipeable there.
    await _pump(tester);

    expect(find.byIcon(Icons.chevron_right), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });

  testWidgets('the arrow brings the next items in', (tester) async {
    await _pump(tester);

    await _connectMouse(tester);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    expect(_strip(tester).pixels, greaterThan(0));
    expect(_strip(tester).pixels, lessThanOrEqualTo(_stripWidth));
  });

  testWidgets('a strip whose items all fit scrolls nothing and says nothing', (
    tester,
  ) async {
    await _pump(tester, count: 2);

    await _connectMouse(tester);

    expect(_strip(tester).maxScrollExtent, 0);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });

  testWidgets('a selected item off the edge is brought in', (tester) async {
    await _pump(tester, selected: 9);

    await tester.pumpAndSettle();

    final strip = tester.getRect(find.byType(HStrip));
    final item = tester.getRect(find.text('item 9'));

    expect(item.left, greaterThanOrEqualTo(strip.left - 0.5));
    expect(item.right, lessThanOrEqualTo(strip.right + 0.5));
  });

  testWidgets('and it is brought in by the shortest move, not centred', (
    tester,
  ) async {
    // The item's trailing edge meets the viewport's: 10 items of 100 with the
    // tenth ending at 1000, a 300 viewport — offset 700, not the 850 that
    // centring it would take.
    await _pump(tester, selected: 9);

    await tester.pumpAndSettle();

    expect(_strip(tester).pixels, 700);
  });

  testWidgets('an item already in view is left where it is', (tester) async {
    // Re-aligning a visible item to the leading edge is a jump the user did
    // not ask for: selecting the second of three visible tabs would shunt the
    // strip sideways under their hand.
    await _pump(tester, selected: 1);

    await tester.pumpAndSettle();

    expect(_strip(tester).pixels, 0);
  });
}
