import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/user_account_button.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/pump_at.dart';

/// Whether the account menu offers the sponsor review page: administrators
/// only. The route is also hidden behind a not-found page, but a menu entry
/// that led there for everyone would tell every player the page exists.
class _SignedIn extends AuthController {
  _SignedIn(this._user);

  final User _user;

  @override
  FutureOr<User?> build() => _user;
}

Future<void> _openMenu(WidgetTester tester, {required bool isAdmin}) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox()),
      GoRoute(path: '/admin/sponsors', builder: (_, _) => const SizedBox()),
    ],
  );

  await pumpAtWidth(
    tester,
    1440,
    const Align(alignment: .topRight, child: UserAccountButton()),
    scope: (shell) => ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(
          () => _SignedIn(User(id: 7, nickname: 'zoe', isAdmin: isAdmin)),
        ),
        routerProvider.overrideWith((ref) => router),
      ],
      child: shell,
    ),
  );

  await tester.tap(find.text('zoe'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an administrator\'s menu leads to the sponsor review', (
    tester,
  ) async {
    await _openMenu(tester, isAdmin: true);

    expect(find.byKey(E2eKeys.userMenuSponsorReview), findsOneWidget);
    expect(find.text('Sponsor review'), findsOneWidget);
  });

  testWidgets('a player\'s menu does not mention it', (tester) async {
    await _openMenu(tester, isAdmin: false);

    // The menu is open — the ordinary entries are there — and this one is not.
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byKey(E2eKeys.userMenuSponsorReview), findsNothing);
    expect(find.text('Sponsor review'), findsNothing);
  });

  testWidgets('choosing it opens the review page', (tester) async {
    await _openMenu(tester, isAdmin: true);

    await tester.tap(find.byKey(E2eKeys.userMenuSponsorReview));
    await tester.pumpAndSettle();

    final router = ProviderScope.containerOf(
      tester.element(find.byType(UserAccountButton)),
    ).read(routerProvider);

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/admin/sponsors',
    );
  });
}
