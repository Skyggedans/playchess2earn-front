import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';

const _narrow = Key('narrow');
const _wide = Key('wide');

Widget _area({required double at}) {
  return AdaptiveArea(
    at: at,
    narrow: (_) => const SizedBox(key: _narrow),
    wide: (_) => const SizedBox(key: _wide),
  );
}

void main() {
  Future<void> pumpAt(WidgetTester tester, double width, Widget child) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.reset);

    await tester.pumpWidget(Directionality(textDirection: .ltr, child: child));
  }

  testWidgets('an area exactly at the breakpoint is still narrow', (
    tester,
  ) async {
    await pumpAt(tester, Breakpoints.laptop, _area(at: Breakpoints.laptop));

    expect(find.byKey(_narrow), findsOneWidget);
    expect(find.byKey(_wide), findsNothing);
  });

  testWidgets('one pixel past the breakpoint switches to wide', (tester) async {
    await pumpAt(tester, Breakpoints.laptop + 1, _area(at: Breakpoints.laptop));

    expect(find.byKey(_wide), findsOneWidget);
    expect(find.byKey(_narrow), findsNothing);
  });

  testWidgets('it measures its own area, not the window', (tester) async {
    await pumpAt(
      tester,
      1440,
      Align(
        alignment: .topLeft,
        child: SizedBox(width: 400, child: _area(at: Breakpoints.laptop)),
      ),
    );

    expect(find.byKey(_narrow), findsOneWidget);
    expect(find.byKey(_wide), findsNothing);
  });
}
