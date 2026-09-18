import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/app/router/routes.dart';

void main() {
  testWidgets('full-bleed shell child still provides a Material ancestor', (
    tester,
  ) async {
    // A bare TextField throws "No Material widget found" without an ancestor
    // Material. MaterialApp alone does NOT supply one, so the full-bleed wrapper
    // must — otherwise a page's inputs break while it animates out of the shell.
    await tester.pumpWidget(
      MaterialApp(
        home: RootShellRouteData.wrapShellChild(
          '/signin',
          null,
          const TextField(),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  test('the game page is the one route that pins its own bottom bar', () {
    // The pattern, not the location: `/:id` is the catch-all, and a predicate
    // over locations would have to know every literal route that precedes it.
    expect(RootShellRouteData.hasOwnBottomBar('/:id'), isTrue);
    expect(RootShellRouteData.hasOwnBottomBar('/'), isFalse);
    expect(RootShellRouteData.hasOwnBottomBar('/watch'), isFalse);
    expect(RootShellRouteData.hasOwnBottomBar(null), isFalse);
  });
}
