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
  const MainIcons(),
  scope: (shell) => ProviderScope(
    overrides: [currentUserProvider.overrideWith((ref) async => _viewer)],
    child: shell,
  ),
);

void main() {
  testWidgets('the row is the three of them, at one size', (tester) async {
    // The row no longer has a compact form: where the bar has room for it
    // (above the phone rung) it is drawn as the mockup draws it, and on a
    // phone it is not in the bar at all — `MainScaffold` folds it into the
    // drawer, which is where that decision (and its test) lives.
    await _pump(tester, 1440);

    expect(find.byType(IconButton), findsNWidgets(3));
    expect(tester.getSize(find.byType(IconButton).first).width, 48);
    expect(tester.takeException(), isNull);
  });
}
