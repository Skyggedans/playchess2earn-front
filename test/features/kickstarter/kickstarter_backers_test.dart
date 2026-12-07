import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/integration/pages.dart';
import 'package:playchess2earn/src/features/kickstarter/integration/widgets.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'kickstarter_fakes.dart';

final _t = AppLocale.en.buildSync().kickstarter.backers;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Kickstarter backers on the front (EG-877).
void main() {
  group('the backer card on the own profile', () {
    testWidgets('links a pledge only with the code mailed to the Kickstarter '
        'email', (tester) async {
      final repository = FakeKickstarterRepository();

      await pumpKickstarterPage(
        tester,
        page: const SingleChildScrollView(child: KickstarterBackerCard()),
        repository: repository,
      );

      await tester.enterText(
        find.byKey(E2eKeys.kickstarterBackerEmail),
        'ana@example.com',
      );
      await _tap(tester, find.byKey(E2eKeys.kickstarterBackerSend));

      expect(repository.linkCodes, ['ana@example.com']);
      expect(find.text(_t.card.codeSent), findsOneWidget);

      await tester.enterText(
        find.byKey(E2eKeys.kickstarterBackerCode),
        '000000',
      );
      await _tap(tester, find.byKey(E2eKeys.kickstarterBackerConfirm));

      expect(repository.backer.isLinked, isFalse);
      expect(find.text('That code is not right'), findsOneWidget);

      await tester.enterText(
        find.byKey(E2eKeys.kickstarterBackerCode),
        '123456',
      );
      await _tap(tester, find.byKey(E2eKeys.kickstarterBackerConfirm));

      expect(repository.backer.isLinked, isTrue);
      expect(find.text(_t.card.linked), findsOneWidget);
      expect(find.byType(BackerBadge), findsOneWidget);
    });

    testWidgets('a linked backer chooses to appear on the wall', (
      tester,
    ) async {
      final repository = FakeKickstarterRepository()
        ..backer = const MyBacker(
          isLinked: true,
          isActive: true,
          showPublicly: false,
        );

      await pumpKickstarterPage(
        tester,
        page: const SingleChildScrollView(child: KickstarterBackerCard()),
        repository: repository,
      );

      final box = find.byKey(E2eKeys.kickstarterBackerShowOnWall);

      await tester.tapAt(tester.getTopLeft(box) + const Offset(10, 10));
      await tester.pumpAndSettle();
      await _tap(tester, find.text(_t.card.save));

      expect(repository.backer.showPublicly, isTrue);
    });
  });

  group('the backers wall', () {
    testWidgets('invites the first backers while it is empty', (tester) async {
      await pumpKickstarterPage(tester, page: const BackersWallPage());

      expect(find.byKey(E2eKeys.kickstarterBackersEmpty), findsOneWidget);
      expect(find.text(_t.empty), findsOneWidget);
    });

    testWidgets('shows each name with its tier badge', (tester) async {
      final repository = FakeKickstarterRepository()
        ..wallResult = const BackerWall(
          entries: [
            BackerWallEntry(
              name: 'Bo',
              badgeLabel: 'Club Backer',
              badgeIcon: 'club',
            ),
            BackerWallEntry(
              name: 'player7',
              badgeLabel: 'Early Bird',
              badgeIcon: 'bird',
              profileNickname: 'player7',
            ),
          ],
          total: 2,
          page: 0,
          pageSize: 48,
        );

      await pumpKickstarterPage(
        tester,
        page: const BackersWallPage(),
        repository: repository,
      );

      expect(find.text('Bo'), findsOneWidget);
      expect(find.text('player7'), findsOneWidget);
      expect(find.byType(BackerBadge), findsNWidgets(2));
    });
  });

  test('a lobby row carries the creator\'s backer badge', () {
    final game = Game.defaults().copyWith(
      creator: const User(
        id: 7,
        nickname: 'ana',
        backerBadgeLabel: 'Kickstarter Backer',
        backerBadgeIcon: 'rocket',
      ),
    );

    final row = lobbyRowFrom(
      game,
      null,
      DateTime(2027, 3, 1),
      fallbackPosition: 1,
    );

    expect(row.backerBadgeLabel, 'Kickstarter Backer');
    expect(row.backerBadgeIcon, 'rocket');
  });

  testWidgets('the badge names itself to a screen reader and on hover', (
    tester,
  ) async {
    await pumpKickstarterPage(
      tester,
      page: const BackerBadge(label: 'Early Bird', icon: 'bird'),
    );

    expect(find.byTooltip('Early Bird'), findsOneWidget);
    expect(find.byIcon(BackerBadge.iconFor('bird')), findsOneWidget);
  });
}
