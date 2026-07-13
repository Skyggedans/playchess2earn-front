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
        home: RootShellRouteData.wrapShellChild('/signin', const TextField()),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
