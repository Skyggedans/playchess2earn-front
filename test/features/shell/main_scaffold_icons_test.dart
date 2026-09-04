import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_icons.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/pump_at.dart';

const _viewer = User(id: 7, email: 'zoe@example.com', nickname: 'zoe');

Future<void> _pump(WidgetTester tester, double width) => pumpAtWidth(
  tester,
  width,
  MainIcons(isCompact: width <= 560),
  scope: (shell) => ProviderScope(
    overrides: [currentUserProvider.overrideWith((ref) async => _viewer)],
    child: shell,
  ),
);

void main() {
  testWidgets('the icon row survives a phone, glyphs and all', (tester) async {
    // It used to be dropped below 720, and notifications, messages and running
    // games were then reachable nowhere: not on the tab bar, not in the drawer.
    await _pump(tester, 390);

    expect(find.byType(IconButton), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a phone the glyphs shrink rather than the row going away', (
    tester,
  ) async {
    // The box keeps its 48px tap target either way — the mockup's 34px is a
    // visual size, and shrinking a tap target below 48 is a different problem
    // from fitting an app bar.
    await _pump(tester, 1440);

    final wide = _glyphSize(tester);

    await _pump(tester, 390);

    expect(_glyphSize(tester), lessThan(wide));
    expect(tester.getSize(find.byType(IconButton).first).width, 48);
  });
}

double _glyphSize(WidgetTester tester) =>
    IconTheme.of(tester.element(find.byType(Icon).first)).size!;
