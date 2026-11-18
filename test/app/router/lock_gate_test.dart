// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/enums/account_lock_kind.dart';
import 'package:playchess2earn/src/features/user/integration/pages.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';

// caseId null on purpose: the lockout's verdict card is then omitted, so no
// data provider is touched and the gate is tested in isolation.
final _lockedUser = User(
  id: 7,
  email: 'a@example.com',
  nickname: 'winged004',
  lock: AccountLock(
    reason: 'Engine assistance confirmed by Tribunal',
    lockedAt: DateTime(2026, 6, 12),
  ),
);

User _lockedAs(AccountLockKind kind) => User(
  id: 7,
  email: 'a@example.com',
  nickname: 'winged004',
  lock: AccountLock(
    reason: 'Engine assistance confirmed by Tribunal',
    lockedAt: DateTime(2026, 6, 12),
    kind: kind,
  ),
);

const _unlockedUser = User(id: 8, email: 'b@example.com', nickname: 'alex');

Future<void> _pump(
  WidgetTester tester, {
  required String location,
  required AsyncValue<User?> auth,
  String? fullPath,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // The signed-in shell reads the geo decision to decide whether to show
        // a balance; without this the widget under test would open a real HTTP
        // request and leave its timer pending.
        geoStatusProvider.overrideWith(
          (ref) => Future.value(
            const GeoStatus(decision: .allowed, freePlayAvailable: true),
          ),
        ),
        currentUserProvider.overrideWith(
          (ref) => switch (auth) {
            AsyncData(:final value) => Future.value(value),
            AsyncError(:final error) => Future<User?>.error(error),
            // Never completes -> the provider stays in AsyncLoading.
            _ => Completer<User?>().future,
          },
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: LockGate(
            location: location,
            fullPath: fullPath,
            navigator: const Text('page body'),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('a locked account gets the lockout instead of the app shell', (
    tester,
  ) async {
    await _pump(tester, location: '/@me', auth: AsyncData<User?>(_lockedUser));

    expect(find.byType(LockoutPage), findsOneWidget);
    // The app bar is GONE, not merely covered: no nav, and no page body
    // mounted underneath fetching data they may not see.
    expect(find.byType(MainScaffold), findsNothing);
    expect(find.text('page body'), findsNothing);
  });

  /// The lobby, matchmaking, the tournaments and every other road to a board
  /// stay behind the lockout. A game's own page does not (below): it shows a
  /// board, it does not seat anyone, and the server refuses a locked account a
  /// seat (423) whatever the client draws.
  testWidgets('GR-PRES-09: every route that leads to a seat is covered', (
    tester,
  ) async {
    for (final location in [
      '/',
      '/play',
      '/tournaments',
      '/players',
      '/settings',
      '/wallet/deposit',
    ]) {
      await _pump(
        tester,
        location: location,
        auth: AsyncData<User?>(_lockedUser),
      );

      expect(
        find.byType(LockoutPage),
        findsOneWidget,
        reason: 'locked at $location',
      );
      expect(find.text('page body'), findsNothing, reason: location);
    }
  });

  /// The lockout's "Replay →" opens the game the case is about. The page
  /// only shows the board — anything a locked player tries there, the server
  /// refuses with 423 — so it renders in the ordinary shell.
  testWidgets("a game's own page opens in the app shell under a lock", (
    tester,
  ) async {
    await _pump(
      tester,
      location: '/g-4087',
      fullPath: '/:id',
      auth: AsyncData<User?>(_lockedUser),
    );

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.byType(MainScaffold), findsOneWidget);
    expect(find.text('page body'), findsOneWidget);
  });

  /// "A lock never traps what's yours": the withdrawal form is a dialog, and
  /// under a lock it opens over the lockout rather than over an app shell the
  /// player may not see.
  for (final (location, fullPath) in const [
    ('/wallet/withdraw', '/wallet/withdraw'),
    ('/wallet/withdraw/12', '/wallet/withdraw/:id'),
  ]) {
    testWidgets('$location opens over the lockout under a lock', (
      tester,
    ) async {
      await _pump(
        tester,
        location: location,
        fullPath: fullPath,
        auth: AsyncData<User?>(_lockedUser),
      );

      expect(find.byType(LockoutPage), findsOneWidget);
      expect(find.text('page body'), findsOneWidget);
      expect(find.byType(MainScaffold), findsNothing);
    });
  }

  /// A FREEZE keeps the wallet's way out (EG-782): the history and the
  /// withdrawal both open as dialogs over the lockout.
  for (final (location, fullPath) in const [
    ('/wallet/history', '/wallet/history'),
    ('/wallet/withdraw', '/wallet/withdraw'),
  ]) {
    testWidgets('$location opens over the lockout under a freeze', (
      tester,
    ) async {
      await _pump(
        tester,
        location: location,
        fullPath: fullPath,
        auth: AsyncData<User?>(_lockedAs(.freeze)),
      );

      expect(find.byType(LockoutPage), findsOneWidget);
      expect(find.text('page body'), findsOneWidget);
    });
  }

  /// A BAN closes both (EG-782): the server refuses them with 403, so the
  /// client offers no dialog that could only fail.
  for (final (location, fullPath) in const [
    ('/wallet/history', '/wallet/history'),
    ('/wallet/withdraw', '/wallet/withdraw'),
    ('/wallet/withdraw/12', '/wallet/withdraw/:id'),
  ]) {
    testWidgets('$location stays behind the lockout under a ban', (
      tester,
    ) async {
      await _pump(
        tester,
        location: location,
        fullPath: fullPath,
        auth: AsyncData<User?>(_lockedAs(.ban)),
      );

      expect(find.byType(LockoutPage), findsOneWidget);
      expect(find.text('page body'), findsNothing);
    });
  }

  /// The owner's call: a locked player may withdraw at any time, so they may
  /// also pass the identity check a larger withdrawal needs. It is a page, not
  /// a dialog, so it renders in the ordinary shell.
  testWidgets('a locked player reaches the identity check', (tester) async {
    await _pump(
      tester,
      location: '/settings/verification',
      fullPath: '/settings/verification',
      auth: AsyncData<User?>(_lockedUser),
    );

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.byType(MainScaffold), findsOneWidget);
    expect(find.text('page body'), findsOneWidget);
  });

  testWidgets('a locked player is still kept out of the settings', (
    tester,
  ) async {
    for (final location in ['/settings/profile', '/settings/verification/x']) {
      await _pump(
        tester,
        location: location,
        auth: AsyncData<User?>(_lockedUser),
      );

      expect(find.byType(LockoutPage), findsOneWidget, reason: location);
      expect(find.text('page body'), findsNothing, reason: location);
    }
  });

  // The sign-out escape hatch: without this a locked player could never leave
  // the screen, because Log out routes through /signin.
  testWidgets('the auth flow stays reachable while locked', (tester) async {
    await _pump(
      tester,
      location: '/signin',
      auth: AsyncData<User?>(_lockedUser),
    );

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.text('page body'), findsOneWidget);
  });

  // Emailed links must keep working: the gate must not swallow a token route.
  testWidgets('a full-bleed token route is not swallowed while locked', (
    tester,
  ) async {
    await _pump(
      tester,
      location: '/emailconfirm/abc',
      auth: AsyncData<User?>(_lockedUser),
    );

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.text('page body'), findsOneWidget);
  });

  /// The one action the lockout screen offers must not be the one page the
  /// lockout screen swallows.
  testWidgets('the appeal screen is reachable while locked', (tester) async {
    await _pump(
      tester,
      location: '/appeal',
      auth: AsyncData<User?>(_lockedUser),
    );

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.text('page body'), findsOneWidget);
  });

  /// And after the lock is lifted: winning an appeal removes the lock, and the
  /// decision that gave the account back still has to be readable.
  testWidgets('the appeal screen stays reachable once unlocked', (
    tester,
  ) async {
    await _pump(
      tester,
      location: '/appeal',
      auth: AsyncData<User?>(_unlockedUser),
    );

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.text('page body'), findsOneWidget);
  });

  // The cold-start flash is DELIBERATE. Gating on isLoading instead would
  // spinner-block every route on every cold start for every user, including
  // anonymous visitors and SEO crawls. Pinned so nobody "fixes" it.
  testWidgets('a still-resolving session renders the app, not the lockout', (
    tester,
  ) async {
    await _pump(tester, location: '/@me', auth: const AsyncLoading<User?>());

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.byType(MainScaffold), findsOneWidget);
  });

  testWidgets('a signed-out visitor renders the app', (tester) async {
    await _pump(tester, location: '/', auth: const AsyncData<User?>(null));

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.byType(MainScaffold), findsOneWidget);
  });

  // The visitor guarantee, as a test: the gate reads the VIEWER's session, so
  // an unlocked viewer browsing a locked player's profile is unaffected.
  testWidgets('an unlocked viewer sees the ordinary profile page', (
    tester,
  ) async {
    await _pump(
      tester,
      location: '/@winged004',
      auth: const AsyncData<User?>(_unlockedUser),
    );

    expect(find.byType(LockoutPage), findsNothing);
    expect(find.byType(MainScaffold), findsOneWidget);
  });
}
