import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/integration/pages.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kickstarter_fakes.dart';

final _t = AppLocale.en.buildSync().kickstarter.landing;

KickstarterLanding _landing(
  KickstarterCampaignStatus status, {
  int? subscriberCount,
  KickstarterPoll? poll,
}) => KickstarterLanding(
  campaign: KickstarterCampaign(
    status: status,
    kickstarterUrl: 'https://www.kickstarter.com/projects/pic/board',
    goalCents: 1000000,
    pledgedCents: 400000,
  ),
  subscriberCount: subscriberCount,
  faq: const [
    KickstarterFaqItem(question: 'When does it ship?', answer: '[TBD]'),
  ],
  tiers: const [
    KickstarterTier(
      name: 'Early bird',
      description: 'The board',
      price: '[TBD]',
      delivery: '[TBD]',
    ),
  ],
  poll: poll,
);

const _poll = KickstarterPoll(
  question: 'Which finish first?',
  options: ['Walnut', 'Maple'],
  counts: [3, 1],
  isOpen: true,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The PlayInChess Board's Kickstarter landing (EG-876).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the status decides the plate, the button and the progress', () {
    for (final (status, badge, action, hasProgress) in [
      (
        KickstarterCampaignStatus.prelaunch,
        _t.badges.comingSoon,
        _t.actions.notifyMe,
        false,
      ),
      (
        KickstarterCampaignStatus.live,
        _t.badges.live,
        _t.actions.backOnKickstarter,
        true,
      ),
      (
        KickstarterCampaignStatus.funded,
        _t.badges.funded,
        _t.actions.viewCampaign,
        true,
      ),
      (
        KickstarterCampaignStatus.ended,
        _t.badges.ended,
        _t.actions.viewCampaign,
        false,
      ),
    ]) {
      testWidgets('${status.name}: $badge, $action', (tester) async {
        await pumpKickstarterPage(
          tester,
          page: const KickstarterLandingPage(),
          repository: FakeKickstarterRepository(
            landingResult: _landing(status),
          ),
        );

        expect(
          find.descendant(
            of: find.byKey(E2eKeys.kickstarterBadge),
            matching: find.text(badge),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(E2eKeys.kickstarterMainAction),
            matching: find.text(action),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(E2eKeys.kickstarterProgress),
          hasProgress ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(E2eKeys.kickstarterNotifyEmail),
          status == .prelaunch ? findsOneWidget : findsNothing,
        );
      });
    }
  });

  testWidgets('a launch alert carries the creator tag the visitor first '
      'arrived with', (tester) async {
    final repository = FakeKickstarterRepository(
      landingResult: _landing(.prelaunch),
    );

    await pumpKickstarterPage(
      tester,
      page: const KickstarterLandingPage(refTag: 'ChessQueen-YT'),
      repository: repository,
    );

    await tester.enterText(
      find.byKey(E2eKeys.kickstarterNotifyEmail),
      'fan@example.com',
    );
    await _tap(tester, find.byKey(E2eKeys.kickstarterNotifySubmit));

    expect(repository.subscriptions.single.email, 'fan@example.com');
    expect(repository.subscriptions.single.refTag, 'chessqueen-yt');
    expect(find.byKey(E2eKeys.kickstarterNotifySent), findsOneWidget);
  });

  testWidgets('a later creator link does not replace the first tag', (
    tester,
  ) async {
    final repository = FakeKickstarterRepository(
      landingResult: _landing(.prelaunch),
    );

    await pumpKickstarterPage(
      tester,
      page: const KickstarterLandingPage(refTag: 'chessqueen-yt'),
      repository: repository,
    );
    await pumpKickstarterPage(
      tester,
      page: const KickstarterLandingPage(refTag: 'pawnstar-tt'),
      repository: repository,
    );

    await tester.enterText(
      find.byKey(E2eKeys.kickstarterNotifyEmail),
      'fan@example.com',
    );
    await _tap(tester, find.byKey(E2eKeys.kickstarterNotifySubmit));

    expect(repository.subscriptions.single.refTag, 'chessqueen-yt');
  });

  testWidgets('a signed-in visitor votes once and then sees the split', (
    tester,
  ) async {
    final repository = FakeKickstarterRepository(
      landingResult: _landing(.prelaunch, poll: _poll),
    );

    await pumpKickstarterPage(
      tester,
      page: const KickstarterLandingPage(),
      repository: repository,
    );

    await _tap(tester, find.text(_t.involved.pollVote).first);

    expect(repository.votes, [0]);
    expect(find.text(_t.involved.pollVote), findsNothing);
    expect(find.text('Walnut — 80%'), findsOneWidget);
    expect(find.text(_t.involved.pollThanks), findsOneWidget);
  });

  testWidgets('the subscriber count shows only when the server sends it', (
    tester,
  ) async {
    await pumpKickstarterPage(
      tester,
      page: const KickstarterLandingPage(),
      repository: FakeKickstarterRepository(
        landingResult: _landing(.prelaunch),
      ),
    );

    expect(find.textContaining('waiting for launch'), findsNothing);

    await pumpKickstarterPage(
      tester,
      page: const KickstarterLandingPage(),
      repository: FakeKickstarterRepository(
        landingResult: _landing(.prelaunch, subscriberCount: 1200),
      ),
    );

    expect(find.text(_t.subscribers(n: 1200)), findsOneWidget);
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets('the [TBD] placeholders keep the layout whole at '
        '${width.toInt()} px', (tester) async {
      tester.view.physicalSize = Size(width, 9000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpKickstarterPage(
        tester,
        page: const KickstarterLandingPage(),
        repository: FakeKickstarterRepository(
          landingResult: _landing(.live, poll: _poll),
        ),
        width: width,
      );

      expect(tester.takeException(), isNull);
      expect(find.text(_t.mediaPlaceholder), findsOneWidget);
      expect(find.textContaining('[TBD]'), findsWidgets);

      final hero = tester.getSize(find.text(_t.name));

      expect(hero.width, greaterThan(0));
      expect(hero.width, lessThanOrEqualTo(width));
    });
  }
}
