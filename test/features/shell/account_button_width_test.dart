import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/user_account_button.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/pump_at.dart';

const _viewer = User(id: 7, email: 'zoe@example.com', nickname: 'zugzwang_zoe');

/// A session that is simply signed in — the button's only input.
class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => _viewer;
}

Future<void> _pump(WidgetTester tester, double width) => pumpAtWidth(
  tester,
  width,
  const Align(alignment: .topRight, child: UserAccountButton()),
  scope: (shell) => ProviderScope(
    overrides: [authControllerProvider.overrideWith(_SignedIn.new)],
    child: shell,
  ),
);

void main() {
  testWidgets('a tablet still knows whose account it is', (tester) async {
    // 834 is the design's own tablet bench, and the mockup keeps the name
    // there. Snapping this to the 860 rung blanked it on exactly that width.
    await _pump(tester, 834);

    expect(find.text('zugzwang_zoe'), findsOneWidget);
  });

  testWidgets('below the mockup rung the avatar stands alone', (tester) async {
    await _pump(tester, 819);

    expect(find.text('zugzwang_zoe'), findsNothing);
  });

  testWidgets('a desktop shows the name and the caret', (tester) async {
    await _pump(tester, 1440);

    expect(find.text('zugzwang_zoe'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_down), findsOneWidget);
  });
}
