import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/brand_campaign_page.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/campaign_budget_bar.dart';

import 'sponsor_fakes.dart';

/// One campaign, and the tournaments it paid for.
///
/// The screen exists because the list can only show aggregates. What it owes
/// beyond them: events that read as events, a refusal that names what is
/// holding it up, and a way to fund the next one without picking the campaign
/// again.
void main() {
  testWidgets('an event reads as a tournament, not as an identifier', (
    tester,
  ) async {
    await _pump(tester, _repository());

    expect(find.text('Nordwing Weekly #12'), findsOneWidget);

    // The campaign's own money, not the event's prize pool — a different
    // number about a different thing.
    expect(find.text('PROMISED'), findsOneWidget);
    expect(find.text('PAID OUT'), findsOneWidget);
  });

  testWidgets('a missing billing member is a link to the team block', (
    tester,
  ) async {
    final repository = _repository(status: .draft);

    repository.nextCampaigns = [
      repository.nextCampaigns.single.copyWith(
        launchBlockers: const [.noBillingMember],
      ),
    ];

    final router = await _pump(tester, repository);

    expect(find.text('Set a billing member in Team'), findsOneWidget);

    await tester.tap(find.text('Set a billing member in Team'));
    await tester.pumpAndSettle();

    final uri = router.routerDelegate.currentConfiguration.uri;

    expect(uri.path, '/brand/nordwing');
    expect(uri.queryParameters['focus'], 'team');
    expect(find.text('the brand page'), findsOneWidget);
  });

  testWidgets('tapping an event opens that tournament', (tester) async {
    final router = await _pump(tester, _repository());

    await tester.tap(find.text('Nordwing Weekly #12'));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/tournament/tourney000001',
    );
  });

  testWidgets('funding the next event carries the campaign with it', (
    tester,
  ) async {
    final router = await _pump(tester, _repository());

    await tester.tap(find.text('Fund a tournament from this campaign'));
    await tester.pumpAndSettle();

    final uri = router.routerDelegate.currentConfiguration.uri;

    expect(uri.path, '/brand/nordwing/launch');
    expect(uri.queryParameters['campaign'], '7');
  });

  testWidgets('a live campaign past its term no longer offers funding', (
    tester,
  ) async {
    // The server's takesEvents already folds in the term, so the button follows
    // the campaign, not its status: live is not the same as open for events.
    await _pump(tester, _repository(takesEvents: false));

    expect(find.text('Fund a tournament from this campaign'), findsNothing);
  });

  testWidgets('the page lists the campaign\'s five checks', (tester) async {
    final repository = _repository(status: .draft);

    repository.nextCampaigns = [
      repository.nextCampaigns.single.copyWith(
        checks: const [
          CampaignCheck(gate: 1, status: .pass, code: .categoryAllowed),
          CampaignCheck(gate: 4, status: .warn, code: .winnersOptIn),
        ],
      ),
    ];

    await _pump(tester, repository);

    expect(find.byKey(E2eKeys.campaignChecks), findsOneWidget);
    expect(find.text('Carried at every event.'), findsOneWidget);
    expect(
      find.text('Winners must opt in before the brand names them.'),
      findsOneWidget,
    );
  });

  testWidgets('a close held up by an event names the event', (tester) async {
    // The list row could only ever say "some event"; this screen has the
    // tournament on hand, so it says which one — before the click, not as a
    // 409 after it.
    await _pump(tester, _repository());

    expect(
      find.textContaining('Nordwing Weekly #12 is still running'),
      findsOneWidget,
    );
    expect(_isEnabled(tester, 'Close'), isFalse);
  });

  testWidgets('an event whose tournament is gone still shows its money', (
    tester,
  ) async {
    final repository = _repository(
      events: const [
        SponsorCampaignEvent(
          tournamentId: 'gone01',
          boost: 300,
          isSettled: true,
        ),
      ],
      blocking: const [],
    );

    await _pump(tester, repository);

    expect(find.textContaining('Tournament gone01'), findsOneWidget);
    expect(find.textContaining('no longer on the platform'), findsOneWidget);
    expect(find.text('PROMISED'), findsOneWidget);
  });

  testWidgets('a draft campaign can be given missions; a live one cannot', (
    tester,
  ) async {
    // A live campaign has already had its mission budget escrowed. Adding to it
    // afterwards would advertise money nobody is holding.
    final draft = _repository(status: .draft, missionBudget: 400)
      ..nextMissions = const [
        SponsorMission(
          id: 1,
          template: .finishEvent,
          status: .draft,
          rewardAmount: 2,
          totalBudget: 400,
          minReputation: 60,
          minAccountAgeDays: 7,
        ),
      ];

    await _pump(tester, draft);

    expect(find.text('Join and finish the tournament'), findsOneWidget);
    expect(find.text('Add a mission'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
    expect(find.textContaining('Reputation 60+'), findsOneWidget);
  });

  testWidgets('an event mission on a campaign with no events is refused here', (
    tester,
  ) async {
    // The server refuses it; letting somebody fill the form in and be told at
    // the end is a worse way to learn.
    final repository = _repository(
      status: .draft,
      missionBudget: 400,
      events: const [],
      blocking: const [],
    );

    await _pump(tester, repository);

    await tester.tap(find.text('Add a mission'));
    await tester.pumpAndSettle();

    expect(find.textContaining('the campaign has none yet'), findsOneWidget);
    expect(_isEnabled(tester, 'Add'), isFalse);
  });

  testWidgets('a campaign with no mission budget says so before offering one', (
    tester,
  ) async {
    await _pump(tester, _repository(status: .draft));

    expect(
      find.textContaining('set nothing aside for missions'),
      findsOneWidget,
    );
    expect(find.text('Add a mission'), findsNothing);
  });

  testWidgets('a running campaign shows its missions read-only', (
    tester,
  ) async {
    final repository = _repository(missionBudget: 400)
      ..nextMissions = const [
        SponsorMission(
          id: 1,
          template: .playGames,
          status: .active,
          threshold: 3,
          rewardAmount: 2,
          totalBudget: 400,
          paid: 40,
          claimsReached: 30,
          claimsPaid: 20,
        ),
      ];

    await _pump(tester, repository);

    expect(find.text('Play 3 games in the tournament'), findsOneWidget);
    expect(find.text('30 reached · 20 paid'), findsOneWidget);
    expect(find.text('Remove'), findsNothing);
    expect(find.text('Add a mission'), findsNothing);
  });

  testWidgets('a quiz mission says where its quiz stands with a reviewer', (
    tester,
  ) async {
    final repository = _repository(missionBudget: 400)
      ..nextMissions = const [
        SponsorMission(
          id: 5,
          template: .brandQuiz,
          status: .active,
          rewardAmount: 2,
          totalBudget: 400,
          quizStatus: .pendingReview,
        ),
      ];

    await _pump(tester, repository);

    expect(find.byKey(E2eKeys.missionQuizStatus(5)), findsOneWidget);
    expect(find.text('Quiz: in review'), findsOneWidget);
  });

  // One test per status: a second pump in the same test keeps the first one's
  // provider overrides.
  for (final (status, label) in const [
    (SponsorQuizStatus.draft, 'Quiz: draft'),
    (SponsorQuizStatus.pendingReview, 'Quiz: in review'),
    (SponsorQuizStatus.approved, 'Quiz: approved'),
    (SponsorQuizStatus.rejected, 'Quiz: rejected'),
  ]) {
    testWidgets('a $status quiz is labelled "$label"', (tester) async {
      final repository = _repository(missionBudget: 400)
        ..nextMissions = [
          SponsorMission(
            id: 5,
            template: .brandQuiz,
            status: .active,
            quizStatus: status,
          ),
        ];

      await _pump(tester, repository);

      expect(find.text(label), findsOneWidget);
    });
  }

  testWidgets('a mission with no quiz status draws no chip', (tester) async {
    final repository = _repository(missionBudget: 400)
      ..nextMissions = const [
        SponsorMission(
          id: 5,
          template: .brandQuiz,
          status: .active,
          quizStatus: .unknown,
        ),
        SponsorMission(id: 6, template: .playGames, status: .active),
      ];

    await _pump(tester, repository);

    // A status this build predates says nothing rather than a wrong thing, and
    // a mission that is not a quiz has no chip at all.
    expect(find.byKey(E2eKeys.missionQuizStatus(5)), findsNothing);
    expect(find.byKey(E2eKeys.missionQuizStatus(6)), findsNothing);
    expect(find.textContaining('Quiz:'), findsNothing);
  });

  testWidgets('the budget bar draws segments with actual height', (
    tester,
  ) async {
    // "It rendered without throwing" is not the same as "it is visible": a
    // childless ColoredBox under a Row's loose constraints collapses to zero
    // height, and the bar shipped invisible until a browser showed it.
    await _pump(tester, _repository());

    final boxes = find
        .descendant(
          of: find.byType(CampaignBudgetBar),
          matching: find.byType(ColoredBox),
        )
        .evaluate()
        .map((element) => tester.getSize(find.byWidget(element.widget)))
        .toList();

    expect(boxes, isNotEmpty);
    expect(boxes.every((size) => size.height > 0), isTrue);
    expect(boxes.every((size) => size.width > 0), isTrue);
  });

  testWidgets('a campaign that promised nothing draws an empty track', (
    tester,
  ) async {
    // Four zero-width segments would be four invisible slivers and a crash
    // waiting on the flex maths; an empty track says "nothing yet" instead.
    final repository = _repository(budget: 0, committed: 0, events: const []);

    await _pump(tester, repository);

    expect(find.byType(CampaignBudgetBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('the package and the term', () {
    testWidgets('a package with a term says both, and when it ends', (
      tester,
    ) async {
      final repository = _repository()..nextPackages = sponsorPackagesFixture();

      repository.nextCampaigns = [
        repository.nextCampaigns.single.copyWith(
          packageId: 'series',
          endsAt: DateTime(2031, 3, 9, 12),
        ),
      ];

      await _pump(tester, repository);

      expect(find.byKey(E2eKeys.campaignTerm), findsOneWidget);
      expect(find.text('Series Partner · 30 days'), findsOneWidget);
      expect(find.text('Ends Mar 9, 2031'), findsOneWidget);
    });

    testWidgets('a package without a term is named and nothing more', (
      tester,
    ) async {
      final repository = _repository()..nextPackages = sponsorPackagesFixture();

      repository.nextCampaigns = [
        repository.nextCampaigns.single.copyWith(packageId: 'event'),
      ];

      await _pump(tester, repository);

      expect(find.text('Event Sponsor'), findsOneWidget);
      expect(find.textContaining('days'), findsNothing);
      expect(find.textContaining('Ends'), findsNothing);
    });

    testWidgets('a draft of a series has a term but no end date yet', (
      tester,
    ) async {
      final repository = _repository(status: .draft)
        ..nextPackages = sponsorPackagesFixture();

      repository.nextCampaigns = [
        repository.nextCampaigns.single.copyWith(packageId: 'series'),
      ];

      await _pump(tester, repository);

      expect(find.text('Series Partner · 30 days'), findsOneWidget);
      expect(find.textContaining('Ends'), findsNothing);
    });

    testWidgets('a campaign opened without a package shows no term', (
      tester,
    ) async {
      final repository = _repository()..nextPackages = sponsorPackagesFixture();

      await _pump(tester, repository);

      expect(find.byKey(E2eKeys.campaignTerm), findsNothing);
    });
  });

  testWidgets('below the package minimum names the figure to reach', (
    tester,
  ) async {
    final repository = _repository(status: .draft)
      ..nextPackages = sponsorPackagesFixture();

    repository.nextCampaigns = [
      repository.nextCampaigns.single.copyWith(
        packageId: 'series',
        launchBlockers: const [.belowPackageMinimum],
      ),
    ];

    await _pump(tester, repository);

    expect(
      find.text('Below the package minimum: raise the budget to ◎2,500.'),
      findsOneWidget,
    );
  });

  testWidgets('a campaign whose events have all run says so and cannot launch', (
    tester,
  ) async {
    final repository = _repository(status: .draft);

    repository.nextCampaigns = [
      repository.nextCampaigns.single.copyWith(
        launchBlockers: const [.eventsAlreadyRun],
      ),
    ];

    await _pump(tester, repository);

    expect(
      find.text(
        'Every event in this campaign has already run; add an upcoming one or '
        'take them out.',
      ),
      findsOneWidget,
    );
    expect(_isEnabled(tester, 'Launch'), isFalse);
  });

  testWidgets('a package the list no longer knows leaves the sentence bare', (
    tester,
  ) async {
    final repository = _repository(status: .draft)
      ..nextPackages = sponsorPackagesFixture();

    repository.nextCampaigns = [
      repository.nextCampaigns.single.copyWith(
        packageId: 'retired',
        launchBlockers: const [.belowPackageMinimum],
      ),
    ];

    await _pump(tester, repository);

    expect(
      find.text('Below the package minimum: raise the budget.'),
      findsOneWidget,
    );
  });

  testWidgets('a saved budget clears the blocker and enables Launch, and the '
      'events and checks stay drawn', (tester) async {
    final repository = _repository(status: .draft)
      ..nextPackages = sponsorPackagesFixture();

    repository.nextCampaigns = [
      repository.nextCampaigns.single.copyWith(
        packageId: 'series',
        launchBlockers: const [.belowPackageMinimum],
        checks: const [
          CampaignCheck(gate: 4, status: .warn, code: .winnersOptIn),
        ],
      ),
    ];
    // The server answers a save with the bare campaign (no events, blockers or
    // checks) and recomputes them on the next read.
    repository.updateAnswer = (saved) {
      repository.nextCampaigns = [saved.copyWith(launchBlockers: const [])];

      return saved.copyWith(
        events: const [],
        checks: const [],
        launchBlockers: const [],
      );
    };

    await _pump(tester, repository);

    expect(
      find.text('Below the package minimum: raise the budget to ◎2,500.'),
      findsOneWidget,
    );
    expect(_isEnabled(tester, 'Launch'), isFalse);

    final reads = repository.campaignCalls;

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '2500');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Below the package minimum'), findsNothing);
    expect(_isEnabled(tester, 'Launch'), isTrue);
    expect(find.text('Nordwing Weekly #12'), findsWidgets);
    expect(find.byKey(E2eKeys.campaignChecks), findsOneWidget);
    expect(repository.campaignCalls, reads + 1);
  });
}

final DateTime _startsAt = DateTime.utc(2026, 8, 24, 18);

/// The ui-kit buttons keep their callback private, so a disabled one is read
/// off the gesture detector underneath — the same way the tournament CTA tests
/// do it.
bool _isEnabled(WidgetTester tester, String label) {
  final button = tester.widget<GestureDetector>(
    find
        .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
        .first,
  );

  return button.onTap != null;
}

FakeSponsorRepository _repository({
  double budget = 5000,
  double committed = 800,
  double missionBudget = 0,
  SponsorCampaignStatus status = SponsorCampaignStatus.live,
  List<SponsorCampaignEvent>? events,
  List<String>? blocking,
  bool? takesEvents,
}) => FakeSponsorRepository()
  ..nextCampaigns = [
    SponsorCampaign(
      id: 7,
      name: 'Spring arenas',
      status: status,
      takesEvents: takesEvents ?? status == SponsorCampaignStatus.live,
      missionBudget: missionBudget,
      prizeBoostBudget: budget,
      committedBoost: committed,
      spentBoost: 300,
      refundedBoost: 100,
      remainingBudget: budget - committed,
      feeAmount: 500,
      fundedAt: DateTime.utc(2026, 3, 12),
      events:
          events ??
          [
            SponsorCampaignEvent(
              tournamentId: 'tourney000001',
              boost: 500,
              paidAmount: 300,
              refundedAmount: 100,
              tournament: SponsorEvent(
                id: 'tourney000001',
                name: 'Nordwing Weekly #12',
                slug: 'nw12',
                speed: .blitz,
                timeBaseMs: 180000,
                timeIncrementMs: 0,
                startsAt: _startsAt,
                status: .running,
                players: 118,
                pool: 1350,
                sponsorBoost: 500,
              ),
            ),
          ],
      closeBlockers: blocking == null || blocking.isNotEmpty
          ? const [CampaignBlocker.eventsStillRunning]
          : const <CampaignBlocker>[],
      blockingTournamentIds: blocking ?? const ['tourney000001'],
    ),
  ];

Future<GoRouter> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/brand/nordwing/campaigns/7',
    routes: [
      GoRoute(
        path: '/brand/nordwing/campaigns/7',
        builder: (_, _) => const Scaffold(
          body: BrandCampaignPage(slug: 'nordwing', campaignId: 7),
        ),
      ),
      GoRoute(
        path: '/tournament/:id',
        builder: (_, _) => const Scaffold(body: Text('the tournament')),
      ),
      GoRoute(
        path: '/brand/:slug',
        builder: (_, _) => const Scaffold(body: Text('the brand page')),
      ),
      GoRoute(
        path: '/brand/:slug/launch',
        builder: (_, _) => const Scaffold(body: Text('the launch flow')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return router;
}
