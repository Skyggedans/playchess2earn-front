import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/integration/pages.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';

import 'kickstarter_fakes.dart';

final _t = AppLocale.en.buildSync().kickstarter;

Future<void> _enter(WidgetTester tester, String label, String text) async {
  // The auth field draws its label above the input, not inside it.
  final field = find
      .descendant(
        of: find.byWidgetPredicate(
          (w) => w is AuthTextField && w.label == label,
        ),
        matching: find.byType(EditableText),
      )
      .first;

  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// A GoldButton draws itself at 45% when it has no handler.
/// Ticks a consent row by its box, at the left: the middle of the terms row
/// is its link, which opens the terms instead.
Future<void> _tick(WidgetTester tester, Key key) async {
  final row = find.byKey(key);

  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tapAt(tester.getTopLeft(row) + const Offset(10, 10));
  await tester.pumpAndSettle();
}

bool _isEnabled(WidgetTester tester, Key key) {
  final opacity = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Opacity),
  );

  return tester.widget<Opacity>(opacity.first).opacity == 1;
}

/// The creator program's pages (EG-875).
void main() {
  group('the sign-up page', () {
    testWidgets('says what the board is, that it is coming to Kickstarter '
        'and how the pool is shared', (tester) async {
      await pumpKickstarterPage(tester, page: const CreatorsProgramPage());

      expect(find.text(_t.creators.title), findsOneWidget);
      expect(find.text(_t.creators.soonBadge), findsOneWidget);
      expect(find.text(_t.creators.rewardBody), findsOneWidget);
    });

    testWidgets('sends an application only once all three agreements are '
        'ticked, with what was typed and no honeypot value', (tester) async {
      final repository = FakeKickstarterRepository();

      await pumpKickstarterPage(
        tester,
        page: const CreatorsProgramPage(),
        repository: repository,
      );

      await _enter(tester, _t.creators.fields.displayName, 'Queen');
      await _enter(tester, _t.creators.fields.nickname, 'ChessQueen');
      await _enter(tester, _t.creators.fields.email, 'queen@example.com');
      await _enter(tester, _t.creators.fields.country, 'de');
      await _enter(tester, _t.creators.fields.url, 'https://youtube.com/@q');
      await _enter(tester, _t.creators.fields.audience, '12000');
      await _enter(tester, _t.creators.fields.language, 'English');

      expect(_isEnabled(tester, E2eKeys.creatorSubmit), isFalse);

      await _tick(tester, E2eKeys.creatorAgreeTerms);
      await _tick(tester, E2eKeys.creatorAgreeData);

      expect(_isEnabled(tester, E2eKeys.creatorSubmit), isFalse);

      await _tick(tester, E2eKeys.creatorAgreeDisclosure);

      expect(_isEnabled(tester, E2eKeys.creatorSubmit), isTrue);

      await _tap(tester, find.byKey(E2eKeys.creatorSubmit));

      final sent = repository.applications.single;

      expect(sent.nickname, 'ChessQueen');
      expect(sent.country, 'DE');
      expect(sent.platforms.single.audience, 12000);
      expect(sent.website, isNull);
      expect(find.byKey(E2eKeys.creatorSent), findsOneWidget);
    });

    testWidgets('the honeypot is never drawn', (tester) async {
      await pumpKickstarterPage(tester, page: const CreatorsProgramPage());

      expect(
        find.byKey(E2eKeys.creatorHoneypot, skipOffstage: true),
        findsNothing,
      );
    });

    testWidgets('a mailed link confirms the email on arrival', (tester) async {
      final repository = FakeKickstarterRepository();

      await pumpKickstarterPage(
        tester,
        page: const CreatorsProgramPage(confirmToken: 'tok'),
        repository: repository,
      );

      expect(repository.confirmedTokens, ['tok']);
      expect(find.text(_t.creators.confirmedTitle), findsOneWidget);
    });

    testWidgets('a dead link says so', (tester) async {
      await pumpKickstarterPage(
        tester,
        page: const CreatorsProgramPage(confirmToken: 'old'),
        repository: FakeKickstarterRepository(isConfirmValid: false),
      );

      expect(find.text(_t.creators.confirmFailed), findsOneWidget);
    });
  });

  group('the dashboard', () {
    testWidgets('shows the links, the counts and the estimated share in '
        'dollars', (tester) async {
      await pumpKickstarterPage(
        tester,
        page: const CreatorDashboardPage(),
        repository: FakeKickstarterRepository(
          dashboardResult: const CreatorDashboard(
            status: .approved,
            isEmailConfirmed: true,
            links: ['https://playinchess.com/r/chessqueen-yt'],
            clicks: 42,
            subscriptions: 7,
            pledges: 3,
            pledgedCents: 45000,
            estimatedShareCents: 123456,
            publications: [],
          ),
        ),
      );

      expect(
        find.text('https://playinchess.com/r/chessqueen-yt'),
        findsOneWidget,
      );
      expect(find.text('42'), findsOneWidget);
      expect(find.text(r'$1,234.56'), findsOneWidget);
      expect(find.text(_t.dashboard.status.approved), findsOneWidget);
    });

    testWidgets('an account without an application is sent to apply', (
      tester,
    ) async {
      await pumpKickstarterPage(tester, page: const CreatorDashboardPage());

      expect(find.text(_t.dashboard.notCreator), findsOneWidget);
    });
  });

  group('the admin', () {
    testWidgets('is not found for anyone but an admin', (tester) async {
      await pumpKickstarterPage(tester, page: const AdminKickstarterPage());

      expect(find.byType(NotFoundPage), findsOneWidget);
    });

    testWidgets('approves a confirmed application', (tester) async {
      final admin = FakeKickstarterAdminRepository(creators: [adminCreator()]);

      await pumpKickstarterPage(
        tester,
        page: const AdminKickstarterPage(),
        adminRepository: admin,
        isAdmin: true,
      );

      expect(find.text('ChessQueen · Queen'), findsOneWidget);

      await _tap(tester, find.byKey(E2eKeys.adminKickstarterApprove));

      expect(admin.approved, [1]);
    });

    testWidgets('cannot approve an application whose email is unconfirmed', (
      tester,
    ) async {
      await pumpKickstarterPage(
        tester,
        page: const AdminKickstarterPage(),
        adminRepository: FakeKickstarterAdminRepository(
          creators: [adminCreator(isEmailConfirmed: false)],
        ),
        isAdmin: true,
      );

      expect(find.text(_t.admin.unconfirmed), findsOneWidget);

      expect(_isEnabled(tester, E2eKeys.adminKickstarterApprove), isFalse);
    });
  });

  test('money reads as dollars and admin input as cents, rounding down', () {
    expect(formatCents(0), r'$0.00');
    expect(formatCents(123456), r'$1,234.56');
    expect(centsFromDollars(r'$1,234.567'), 123456);
    expect(centsFromDollars('12'), 1200);
    expect(centsFromDollars('abc'), isNull);
    expect(centsFromDollars('-5'), isNull);
  });
}
