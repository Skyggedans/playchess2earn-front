import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/features/admin/application/user_roles_providers.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/errors/role_change_exception.dart';
import 'package:playchess2earn/src/features/admin/integration/pages.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/pump_at.dart';
import 'user_roles_fakes.dart';

final _t = AppLocale.en.buildSync().admin.roles;

Future<FakeUserRolesRepository> _pump(
  WidgetTester tester, {
  FakeUserRolesRepository? repo,
  bool isAdmin = true,
  int viewerId = 1,
  double width = 1440,
  Locale? locale,
}) async {
  final fake = repo ?? FakeUserRolesRepository(accounts: [magnus()]);

  await pumpAtWidth(
    tester,
    width,
    const AdminUsersPage(),
    locale: locale,
    scope: (shell) => ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => User(id: viewerId, nickname: 'root', isAdmin: isAdmin),
        ),
        userRolesRepositoryProvider.overrideWithValue(fake),
      ],
      child: shell,
    ),
  );
  await tester.pumpAndSettle();

  return fake;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String nickname) async {
  await tester.enterText(find.byKey(E2eKeys.adminUsersSearchField), nickname);
  await _tap(tester, find.byKey(E2eKeys.adminUsersSearch));
}

Finder _toggle(AccountRole role, {int userId = 5}) =>
    find.byKey(E2eKeys.adminUsersRoleToggle(userId, role.name.toUpperCase()));

void main() {
  group('the guard', () {
    testWidgets('a player who is not an administrator sees a not-found page', (
      tester,
    ) async {
      final repo = await _pump(tester, isAdmin: false);

      expect(find.byType(NotFoundPage), findsOneWidget);
      expect(find.byKey(E2eKeys.adminUsersSearchField), findsNothing);
      expect(repo.historyReads, 0);
    });

    testWidgets('an administrator sees the search and the audit trail', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text(_t.title), findsOneWidget);
      expect(find.byKey(E2eKeys.adminUsersSearchField), findsOneWidget);
      expect(find.byKey(E2eKeys.adminUsersHistory), findsOneWidget);
    });
  });

  group('the search', () {
    testWidgets('the backers filter lists every Kickstarter backer without '
        'a nickname (EG-877)', (tester) async {
      final repo = await _pump(
        tester,
        repo: FakeUserRolesRepository(accounts: [magnus()])
          ..backers = {'Magnus'},
      );

      await _tap(tester, find.byKey(E2eKeys.adminUsersBackersFilter));

      expect(repo.searches, ['backers:']);
      expect(find.text('Magnus'), findsOneWidget);
    });

    testWidgets('finds an account and shows the roles it holds', (
      tester,
    ) async {
      final repo = await _pump(
        tester,
        repo: FakeUserRolesRepository(
          accounts: [
            magnus(roles: const [.moderator, .user]),
          ],
        ),
      );

      expect(find.text(_t.searchHint), findsOneWidget);

      await _search(tester, 'mag');

      expect(repo.searches, ['mag']);
      expect(find.byKey(E2eKeys.adminUsersAccount(5)), findsOneWidget);
      expect(find.text('Magnus'), findsOneWidget);
      expect(find.text(_t.role.moderator), findsOneWidget);
      expect(find.text(_t.role.user), findsOneWidget);
      // A held role is revoked, one not held is granted.
      expect(find.text(_t.grant(role: _t.role.admin)), findsOneWidget);
      expect(find.text(_t.revoke(role: _t.role.moderator)), findsOneWidget);
    });

    testWidgets('says so when nobody matches', (tester) async {
      await _pump(tester);
      await _search(tester, 'zz');

      expect(find.text(_t.noMatches(query: 'zz')), findsOneWidget);
    });

    testWidgets('marks the admin\'s own account', (tester) async {
      await _pump(tester, viewerId: 5);
      await _search(tester, 'mag');

      expect(find.text(_t.you), findsOneWidget);
    });
  });

  group('a change', () {
    testWidgets('granting asks first, naming the account and the role', (
      tester,
    ) async {
      final repo = await _pump(tester);

      await _search(tester, 'mag');
      await _tap(tester, _toggle(.admin));

      expect(
        find.text(_t.confirmGrantBody(nickname: 'Magnus', role: _t.role.admin)),
        findsOneWidget,
      );
      expect(repo.granted, isEmpty);

      await _tap(tester, find.byKey(E2eKeys.adminUsersConfirm));

      expect(repo.granted, [(5, AccountRole.admin)]);
      // The card reads the new roles back, so the button flips to revoke.
      expect(find.text(_t.revoke(role: _t.role.admin)), findsOneWidget);
    });

    testWidgets('cancelling the confirmation changes nothing', (tester) async {
      final repo = await _pump(tester);

      await _search(tester, 'mag');
      await _tap(tester, _toggle(.moderator));
      await _tap(tester, find.text(_t.cancel));

      expect(repo.granted, isEmpty);
      expect(find.byKey(E2eKeys.adminUsersConfirm), findsNothing);
      expect(find.text(_t.grant(role: _t.role.moderator)), findsOneWidget);
    });

    testWidgets('revoking asks first, then revokes and re-reads the trail', (
      tester,
    ) async {
      final repo = await _pump(
        tester,
        repo: FakeUserRolesRepository(
          accounts: [
            magnus(roles: const [.moderator, .user]),
          ],
        ),
      );
      final readsBefore = repo.historyReads;

      await _search(tester, 'mag');
      await _tap(tester, _toggle(.moderator));

      expect(
        find.text(
          _t.confirmRevokeBody(nickname: 'Magnus', role: _t.role.moderator),
        ),
        findsOneWidget,
      );

      await _tap(tester, find.byKey(E2eKeys.adminUsersConfirm));

      expect(repo.revoked, [(5, AccountRole.moderator)]);
      expect(repo.historyReads, greaterThan(readsBefore));
      expect(find.text(_t.grant(role: _t.role.moderator)), findsOneWidget);
    });

    for (final (refusal, message) in [
      (RoleChangeRefusal.selfRevoke, _t.refusal.selfRevoke),
      (RoleChangeRefusal.lastAdmin, _t.refusal.lastAdmin),
      (RoleChangeRefusal.serviceAccount, _t.refusal.serviceAccount),
      (RoleChangeRefusal.notGrantable, _t.refusal.notGrantable),
      (RoleChangeRefusal.notFound, _t.refusal.notFound),
      (RoleChangeRefusal.forbidden, _t.refusal.forbidden),
      (RoleChangeRefusal.failed, _t.refusal.failed),
    ]) {
      testWidgets('a ${refusal.name} refusal is said in words', (tester) async {
        await _pump(
          tester,
          repo: FakeUserRolesRepository(
            accounts: [
              magnus(roles: const [.admin, .user]),
            ],
            refusal: refusal,
          ),
        );

        await _search(tester, 'mag');
        await _tap(tester, _toggle(.admin));
        await _tap(tester, find.byKey(E2eKeys.adminUsersConfirm));

        expect(find.text(message), findsOneWidget);
        // Nothing changed: the role is still held.
        expect(find.text(_t.revoke(role: _t.role.admin)), findsOneWidget);
      });
    }
  });

  group('the audit trail', () {
    testWidgets('lists who changed which role, newest first as sent', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: FakeUserRolesRepository(
          history: [
            roleChange(id: 2, role: .admin),
            roleChange(id: 1, action: .revoke, target: null),
          ],
        ),
      );

      final granted = find.text(
        _t.history.granted(
          actor: 'root',
          role: _t.role.admin,
          target: 'Magnus',
        ),
      );
      final revoked = find.text(
        _t.history.revoked(
          actor: 'root',
          role: _t.role.moderator,
          target: _t.history.unknownAccount,
        ),
      );

      expect(granted, findsOneWidget);
      expect(revoked, findsOneWidget);
      expect(
        tester.getTopLeft(granted).dy,
        lessThan(tester.getTopLeft(revoked).dy),
      );
    });

    testWidgets('says so when nothing has been changed yet', (tester) async {
      await _pump(tester);

      expect(find.text(_t.history.empty), findsOneWidget);
    });

    testWidgets('a failed read offers a retry', (tester) async {
      await _pump(tester, repo: FakeUserRolesRepository(isHistoryBroken: true));

      expect(find.text(_t.loadFailed), findsOneWidget);
    });
  });

  group('the layout', () {
    for (final width in [390.0, 1440.0]) {
      testWidgets('nothing overflows at $width with a found account', (
        tester,
      ) async {
        await _pump(
          tester,
          width: width,
          repo: FakeUserRolesRepository(
            accounts: [
              magnus(roles: const [.admin, .moderator, .user]),
            ],
            history: [roleChange()],
          ),
        );

        await _search(tester, 'mag');

        expect(tester.takeException(), isNull);

        final card = tester.getSize(find.byKey(E2eKeys.adminUsersAccount(5)));
        final revoke = tester.getSize(_toggle(.admin));

        // Drawn, not merely built: the card and its buttons have real size.
        expect(card.width, greaterThan(200));
        expect(revoke.height, greaterThan(20));
        expect(revoke.width, lessThanOrEqualTo(card.width));
      });
    }

    group('in Arabic', () {
      setUpAll(LocaleSettings.instance.loadAllLocales);

      tearDown(() async {
        await applyAppLanguage(.en);
      });

      testWidgets('lays out right to left at 390 without overflow', (
        tester,
      ) async {
        await tester.runAsync(() => applyAppLanguage(.ar));

        await _pump(
          tester,
          width: 390,
          locale: const Locale('ar'),
          repo: FakeUserRolesRepository(
            accounts: [magnus()],
            history: [roleChange()],
          ),
        );

        await _search(tester, 'mag');

        expect(tester.takeException(), isNull);
        expect(
          Directionality.of(
            tester.element(find.byKey(E2eKeys.adminUsersSearch)),
          ),
          TextDirection.rtl,
        );
        // Translated, not English left behind.
        expect(find.text(_t.title), findsNothing);
        expect(find.text(_t.history.title), findsNothing);
        expect(find.byKey(E2eKeys.adminUsersAccount(5)), findsOneWidget);
      });
    });
  });
}
