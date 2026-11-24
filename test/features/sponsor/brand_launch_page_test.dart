import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_visibility_map_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/brand_launch_page.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/launch_stepper.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/create_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/integration/controllers.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_live_row_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/lobby_brand_band.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/sponsor_tag.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import 'sponsor_fakes.dart';

/// Answers the wizard's one write without a repository behind it, and keeps the
/// draft it was handed so a test can assert what the brand actually sent.
class _FakeCreateTournament implements CreateTournamentUseCase {
  TournamentDraft? lastDraft;

  /// What the wizard was handed back — the live row reads it as the lobby
  /// would, through `getTournament`.
  Tournament? created;

  @override
  Future<Tournament> call(TournamentDraft draft) async {
    lastDraft = draft;

    return created = _created(draft);
  }
}

/// The seventh step reads the event it just created; this answers with the
/// fake's copy, or refuses when nothing was created.
class _CreatedRepository implements TournamentsRepository {
  _CreatedRepository(this._create);

  final _FakeCreateTournament? _create;

  @override
  Future<Tournament> getTournament(String tournamentId) async {
    final created = _create?.created;

    if (created == null) throw StateError('nothing created');

    return created;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// No arena frames — the snapshot is the whole story on the launch page.
class _NoFrames extends TournamentLiveController {
  @override
  Stream<TournamentLiveStandings> build(String tournamentId) =>
      const Stream.empty();
}

Tournament _created(TournamentDraft draft) {
  final now = DateTime.utc(2026, 8, 23, 18);

  return Tournament(
    id: 'tourney000001',
    name: draft.name,
    slug: 'fnb9xk2',
    visibility: draft.visibility,
    status: .scheduled,
    source: .community,
    organizer: const TournamentOrganizer(nickname: 'organizer'),
    variant: draft.variant,
    speed: .blitz,
    timeBaseMs: draft.timeBaseMs,
    timeIncrementMs: draft.timeIncrementMs,
    startsAt: now.add(const Duration(hours: 1)),
    endsAt: now.add(const Duration(hours: 2)),
    durationMins: draft.durationMins,
    playerCount: 0,
    maxPlayers: draft.maxPlayers,
    minPlayers: draft.minPlayers,
    boardsLive: 0,
    isRated: true,
    allowsVoice: draft.allowsVoice,
    recordingMode: draft.recordingMode,
    isClubOnly: draft.isClubOnly,
    minGamesPlayed: draft.minGamesPlayed,
    minReputation: draft.minReputation,
    sponsorName: draft.sponsorName,
    sponsorLogoUrl: draft.sponsorLogoUrl,
    sponsorAccent: draft.sponsorAccent,
    // The fixture brand's page; the draft carries the id, not the slug.
    sponsorSlug: draft.sponsorId == null ? null : 'nordwing',
    prize: TournamentPrizePool(
      model: draft.prizeModel,
      pool: draft.sponsorAmount,
      entryFee: draft.entryFee,
      rakeBps: 1200,
      places: const [],
      sponsorBoost: draft.sponsorAmount,
      isEscrowed: true,
      isPaidOut: false,
    ),
    serverNow: now,
  );
}

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  Size surface = const Size(1000, 2400),
  CreateTournamentUseCase? createUseCase,
  int? campaignId,
  bool settles = true,
  User? user,
  double? balance,
}) async {
  tester.view.physicalSize = surface;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        // The wizard's sponsor step asks who is signed in before it lists the
        // viewer's brands. Nobody, here: the launch flow attached the brand
        // before the wizard opened, so the picker has nothing left to ask.
        currentUserProvider.overrideWith((ref) async => user),
        if (balance != null)
          walletBalanceProvider.overrideWith(
            (ref) async => WalletBalance(
              availableUsd: balance,
              pendingUsd: 0,
              currency: 'USD',
            ),
          ),
        if (createUseCase != null)
          createTournamentUseCaseProvider.overrideWith((ref) => createUseCase),
        // The seventh step's live row reads the created event back and would
        // otherwise open a socket for its frames.
        getTournamentUseCaseProvider.overrideWith(
          (ref) => GetTournamentUseCase(
            repository: _CreatedRepository(
              createUseCase is _FakeCreateTournament ? createUseCase : null,
            ),
          ),
        ),
        tournamentLiveControllerProvider(
          'tourney000001',
        ).overrideWith(_NoFrames.new),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: BrandLaunchPage(slug: 'nordwing', campaignId: campaignId),
          ),
        ),
      ),
    ),
  );

  // A held read keeps a spinner turning, and a turning spinner never settles.
  if (settles) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Drives the five wizard steps the launch page brackets, and creates.
Future<void> _runWizard(WidgetTester tester) async {
  final name = find
      .descendant(
        of: find.byType(TournamentCreateDialog),
        matching: find.byType(TextFormField),
      )
      .first;

  await tester.enterText(name, 'Friday Night Blitz');
  await tester.pumpAndSettle();

  for (final _ in Iterable<int>.generate(4)) {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  // By button, not by text: the rail's own heading reads the same words, and
  // the label carries whatever the brand is putting in — 500 here, 150 there.
  await tester.tap(
    find.descendant(
      of: find.byType(TournamentCreateDialog),
      matching: find.byType(GoldButton),
    ),
  );
  await tester.pumpAndSettle();
}

/// Where the page's own rail says the launch is.
LaunchStep _railStep(WidgetTester tester) =>
    tester.widget<LaunchStepper>(find.byType(LaunchStepper).first).current;

/// The pre-flight with a billing member and room to spend.
BrandBudget _spendable() => const BrandBudget(
  heldBy: 'm.lindqvist',
  isMoneyEnabled: true,
  minEventBoost: 50,
  maxEventBoost: 25000,
);

DioException _notFound() {
  final request = RequestOptions(path: '/sponsors/nordwing');

  return DioException.badResponse(
    statusCode: 404,
    requestOptions: request,
    response: Response(requestOptions: request, statusCode: 404),
  );
}

DioException _offline() => DioException.connectionError(
  requestOptions: RequestOptions(path: '/sponsors/nordwing'),
  reason: 'offline',
);

Finder get _continueButton =>
    find.widgetWithText(GoldButton, 'Continue to the wizard');

/// A disabled button keeps its label but drops its tap handler.
bool _isDisabled(WidgetTester tester) =>
    tester
        .widget<GestureDetector>(
          find.descendant(
            of: _continueButton,
            matching: find.byType(GestureDetector),
          ),
        )
        .onTap ==
    null;

/// What the contribution field itself prints, under the input.
Finder _fieldText(String text) => find.descendant(
  of: find.byType(MoneyInput),
  matching: find.textContaining(text),
);

void main() {
  group('a failed load is not an empty one', () {
    testWidgets('an unknown brand is the not-found page', (tester) async {
      final repository = FakeSponsorRepository()..failWith = _notFound();

      await _pump(tester, repository);

      expect(find.byType(NotFoundPage), findsOneWidget);
      expect(find.byType(PfError), findsNothing);
    });

    testWidgets('a brand that failed to load can be asked for again', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()
        ..nextBudget = _spendable()
        ..failWith = _offline();

      await _pump(tester, repository);

      expect(find.byType(PfError), findsOneWidget);
      expect(find.byType(NotFoundPage), findsNothing);
      expect(find.text('No such sponsor'), findsNothing);

      repository.failWith = null;

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(PfError), findsNothing);
      expect(_continueButton, findsOneWidget);
    });

    testWidgets('campaigns that failed are an error, never an empty list', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()
        ..nextBudget = _spendable()
        ..failCampaignsWith = _offline();

      await _pump(tester, repository);

      expect(find.byType(PfError), findsOneWidget);
      expect(find.text('Start a campaign instead'), findsNothing);

      repository.failCampaignsWith = null;

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(PfError), findsNothing);
      expect(find.text('Start a campaign instead'), findsOneWidget);
    });

    testWidgets('campaigns still loading offer no way to start one', (
      tester,
    ) async {
      final hold = Completer<void>();
      final repository = FakeSponsorRepository()
        ..nextBudget = _spendable()
        ..holdCampaigns = hold;

      await _pump(tester, repository, settles: false);

      expect(find.byType(PfCardSpinner), findsOneWidget);
      expect(find.text('Start a campaign instead'), findsNothing);

      hold.complete();
      await tester.pumpAndSettle();

      expect(find.text('Start a campaign instead'), findsOneWidget);
    });

    testWidgets('a brand with no campaigns is still offered to start one', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()..nextBudget = _spendable();

      await _pump(tester, repository);

      expect(find.text('Start a campaign instead'), findsOneWidget);
      expect(find.byType(PfError), findsNothing);
    });

    testWidgets('while the budget loads the field and the submit are off', (
      tester,
    ) async {
      final hold = Completer<void>();
      final repository = FakeSponsorRepository()
        ..nextBudget = _spendable()
        ..holdBudget = hold;

      await _pump(tester, repository, settles: false);

      expect(_isDisabled(tester), isTrue);
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byType(MoneyInput),
                matching: find.byType(TextField),
              ),
            )
            .enabled,
        isFalse,
      );

      hold.complete();
      await tester.pumpAndSettle();

      expect(_isDisabled(tester), isFalse);
    });

    testWidgets('a refresh that fails does not leave the old bounds in force', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()..nextBudget = _spendable();

      await _pump(tester, repository);

      expect(_isDisabled(tester), isFalse);

      repository.failBudgetWith = _offline();

      ProviderScope.containerOf(
        tester.element(find.byType(BrandLaunchPage)),
      ).invalidate(brandBudgetProvider('nordwing'));

      await tester.pumpAndSettle();

      expect(find.byType(PfError), findsOneWidget);
      expect(_isDisabled(tester), isTrue);
    });

    testWidgets('a budget that failed blocks the submit until it is retried', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()
        ..nextBudget = _spendable()
        ..failBudgetWith = _offline();

      await _pump(tester, repository);

      expect(find.byType(PfError), findsOneWidget);
      expect(_isDisabled(tester), isTrue);

      repository.failBudgetWith = null;

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(PfError), findsNothing);
      expect(_isDisabled(tester), isFalse);

      // The bounds come from the budget that loaded, not from a fallback.
      await tester.enterText(find.byType(TextFormField), '10');
      await tester.pump();

      expect(_fieldText('At least ◎50'), findsOneWidget);
    });
  });

  group('the contribution field', () {
    testWidgets('starts empty, so a typed 5 is not 05', (tester) async {
      final repository = FakeSponsorRepository()..nextBudget = _spendable();

      await _pump(tester, repository);

      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        isEmpty,
      );
    });

    testWidgets('clearing it drops the error and sends no stale amount', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()..nextBudget = _spendable();

      await _pump(tester, repository);

      await tester.enterText(find.byType(TextFormField), '10');
      await tester.pump();

      expect(_fieldText('At least ◎50'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '');
      await tester.pump();

      expect(_fieldText('At least ◎50'), findsNothing);

      await tester.enterText(find.byType(TextFormField), '500');
      await tester.enterText(find.byType(TextFormField), '.');
      await tester.pump();

      await tester.tap(_continueButton);
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(BrandLaunchPage)),
      );

      expect(
        container.read(tournamentCreateControllerProvider).sponsorAmount,
        0,
      );
    });

    testWidgets('keeps digits and a dot, and drops letters', (tester) async {
      final repository = FakeSponsorRepository()..nextBudget = _spendable();

      await _pump(tester, repository);

      await tester.enterText(find.byType(TextFormField), 'abc');
      await tester.pump();

      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        isEmpty,
      );
    });

    testWidgets('says what is wrong with an amount under the field', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()..nextBudget = _spendable();

      await _pump(tester, repository);

      await tester.enterText(find.byType(TextFormField), '10');
      await tester.pump();

      expect(_fieldText('At least ◎50'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '100');
      await tester.pump();

      expect(_fieldText('At least ◎50'), findsNothing);
    });

    testWidgets(
      'the billing member is told when it is more than their balance',
      (tester) async {
        final repository = FakeSponsorRepository()..nextBudget = _spendable();

        // The fixture brand bills user 1.
        await _pump(
          tester,
          repository,
          user: const User(id: 1, nickname: 'm.lindqvist'),
          balance: 100,
        );

        await tester.enterText(find.byType(TextFormField), '500');
        await tester.pump();

        expect(_fieldText('More than your balance (◎100)'), findsOneWidget);
      },
    );

    testWidgets('anyone else is left to the server to judge the balance', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()..nextBudget = _spendable();

      await _pump(
        tester,
        repository,
        user: const User(id: 2, nickname: 'someone.else'),
        balance: 100,
      );

      await tester.enterText(find.byType(TextFormField), '500');
      await tester.pump();

      expect(_fieldText('More than your balance'), findsNothing);
    });

    testWidgets('says so under the field when it is over the ceiling', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()
        ..nextBudget = const BrandBudget(
          heldBy: 'm.lindqvist',
          isMoneyEnabled: true,
          minEventBoost: 50,
          maxEventBoost: 500,
        );

      await _pump(tester, repository);

      await tester.enterText(find.byType(TextFormField), '900');
      await tester.pump();

      expect(_fieldText('At most ◎500 per event'), findsOneWidget);
    });
  });
  testWidgets('the rail shows all seven steps, starting on the brand', (
    tester,
  ) async {
    // Five of the seven are the ordinary create wizard; the rail is drawn so
    // the design's storyboard reads true without inventing wizard steps.
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
        minEventBoost: 50,
        maxEventBoost: 25000,
      );

    await _pump(tester, repository);

    expect(find.byType(LaunchStepper), findsOneWidget);
    expect(find.text('Brand & budget'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
  });

  testWidgets('the launch ends on the live card, not back on the pre-flight', (
    tester,
  ) async {
    // The bug this pins: the wizard's returned id was thrown away and the
    // route pushed again, so the seventh step could never light and the brand
    // was shown the pre-flight it had just finished.
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    final create = _FakeCreateTournament();

    await _pump(tester, repository, createUseCase: create);

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    await _runWizard(tester);

    // The wizard hands the id back rather than drawing a second confirmation
    // or walking off to the tournament by itself.
    expect(find.byType(TournamentCreateDialog), findsNothing);
    expect(find.text('Your tournament is live'), findsOneWidget);
    expect(find.text('Open the tournament'), findsOneWidget);
    expect(find.text('Continue to the wizard'), findsNothing);

    // The brand and its money went with it.
    expect(create.lastDraft?.sponsorId, 42);
    expect(create.lastDraft?.sponsorAmount, 500);
  });

  testWidgets('the seventh step draws the event the way the lobby will', (
    tester,
  ) async {
    // The storyboard's last frame is the lobby: the brand's band over the
    // row, the Sponsored tag, and who has joined against the pool. The page
    // the organizer lands on shows exactly that, read back from the server.
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    final create = _FakeCreateTournament();

    await _pump(tester, repository, createUseCase: create);

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    await _runWizard(tester);

    final row = find.byType(TournamentLiveRowBlock);

    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.byType(LobbyBrandBand)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('NORDWING')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.byType(SponsorTag)),
      findsOneWidget,
    );
    expect(find.text('0 joined · pool'), findsOneWidget);
  });

  testWidgets('the pre-flight maps where the brand will show up', (
    tester,
  ) async {
    // The map is placements, not reach: it claims the surfaces that exist and
    // labels the one that does not, and it names none of the impressions the
    // design's dashboard drew.
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository);

    expect(find.byType(BrandVisibilityMap), findsOneWidget);
    expect(find.textContaining('Where NORDWING will show up'), findsOneWidget);
    expect(find.text('LOBBY ROW'), findsOneWidget);
    expect(find.text('CARD IN THE RAIL'), findsOneWidget);
    expect(find.text('BOARD WATERMARK'), findsOneWidget);
    expect(find.text('planned'), findsOneWidget);
    expect(find.text('live'), findsNWidgets(6));
    expect(find.text('CREATE WIZARD — STEP 4'), findsOneWidget);
  });

  testWidgets('once it is live the map points at the event itself', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository, createUseCase: _FakeCreateTournament());

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    await _runWizard(tester);

    final map = tester.widget<BrandVisibilityMap>(
      find.byType(BrandVisibilityMap),
    );

    expect(map.tournamentId, 'tourney000001');
    expect(find.textContaining('Where NORDWING shows up now'), findsOneWidget);
  });

  testWidgets('the map folds to one column on a phone without overflowing', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository, surface: const Size(420, 3200));

    expect(find.byType(BrandVisibilityMap), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a live campaign can fund the event, and caps what it costs', (
    tester,
  ) async {
    // Two ceilings, two sentences: "more than the brand allows" and "more than
    // this campaign has left" are different problems with different fixes.
    final repository = FakeSponsorRepository()
      ..nextBudget = _spendable()
      ..nextCampaigns = const [
        SponsorCampaign(
          id: 7,
          name: 'Spring arenas',
          status: .live,
          takesEvents: true,
          prizeBoostBudget: 5000,
          committedBoost: 4800,
          remainingBudget: 200,
        ),
      ];

    final create = _FakeCreateTournament();

    await _pump(tester, repository, createUseCase: create);

    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Spring arenas').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    expect(find.textContaining('This campaign has ◎200 left'), findsOneWidget);
    expect(find.byType(TournamentCreateDialog), findsNothing);

    // Inside the campaign's remaining budget, it goes through and the plan
    // travels with the request.
    await tester.enterText(find.byType(TextFormField), '150');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    await _runWizard(tester);

    expect(create.lastDraft?.campaignId, 7);
    expect(create.lastDraft?.sponsorAmount, 150);
  });

  testWidgets('arriving from a campaign preselects it and takes its ceiling', (
    tester,
  ) async {
    // The organizer picked the campaign on its own screen; asking again on the
    // pre-flight would be asking twice.
    final repository = FakeSponsorRepository()
      ..nextBudget = _spendable()
      ..nextCampaigns = const [
        SponsorCampaign(
          id: 7,
          name: 'Spring arenas',
          status: .live,
          takesEvents: true,
          prizeBoostBudget: 5000,
          committedBoost: 4800,
          remainingBudget: 200,
        ),
      ];

    final create = _FakeCreateTournament();

    await _pump(tester, repository, createUseCase: create, campaignId: 7);

    // Its ceiling applies without anybody touching the dropdown.
    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    expect(find.textContaining('This campaign has ◎200 left'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '150');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    await _runWizard(tester);

    expect(create.lastDraft?.campaignId, 7);
  });

  testWidgets('a draft campaign is not offered — it holds nothing yet', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = _spendable()
      ..nextCampaigns = const [
        SponsorCampaign(id: 7, name: 'Spring arenas', status: .draft),
      ];

    await _pump(tester, repository);

    expect(find.byType(DropdownButtonFormField<int?>), findsNothing);
    expect(find.text('Start a campaign instead'), findsOneWidget);
  });

  testWidgets('a live campaign past its term is not offered', (tester) async {
    // The server folds the term into takesEvents; the status alone says live.
    final repository = FakeSponsorRepository()
      ..nextBudget = _spendable()
      ..nextCampaigns = const [
        SponsorCampaign(id: 7, name: 'Spring arenas', status: .live),
      ];

    await _pump(tester, repository);

    expect(find.byType(DropdownButtonFormField<int?>), findsNothing);
  });

  testWidgets('a deep-linked campaign that is not on offer leaves the '
      'dropdown standing', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = _spendable()
      ..nextCampaigns = const [
        SponsorCampaign(
          id: 7,
          name: 'Spring arenas',
          status: .live,
          takesEvents: true,
        ),
      ];

    await _pump(tester, repository, campaignId: 99);

    expect(tester.takeException(), isNull);
    expect(find.byType(DropdownButtonFormField<int?>), findsOneWidget);
  });

  testWidgets('with no campaign chosen the event is funded on its own', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = _spendable()
      ..nextCampaigns = const [
        SponsorCampaign(
          id: 7,
          name: 'Spring arenas',
          status: .live,
          takesEvents: true,
          prizeBoostBudget: 5000,
          remainingBudget: 5000,
        ),
      ];

    final create = _FakeCreateTournament();

    await _pump(tester, repository, createUseCase: create);

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    await _runWizard(tester);

    expect(create.lastDraft?.campaignId, isNull);
    expect(create.lastDraft?.sponsorId, 42);
  });

  testWidgets('the rail lights its seventh step once the event exists', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository, createUseCase: _FakeCreateTournament());

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    await _runWizard(tester);

    final stepper = tester.widget<LaunchStepper>(
      find.byType(LaunchStepper).first,
    );

    expect(stepper.current, LaunchStep.live);
  });

  testWidgets('the rail follows the wizard behind the modal', (tester) async {
    // The design's seven steps are one storyboard, so the rail on the page has
    // to move as the organizer walks the wizard — it used to sit on the brand
    // until the event existed and then jump straight to the seventh step.
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository, createUseCase: _FakeCreateTournament());

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    // The page stays in the tree behind the dialog's translucent barrier, so
    // its rail can be read while the wizard is open.
    expect(_railStep(tester), LaunchStep.format);

    final name = find
        .descendant(
          of: find.byType(TournamentCreateDialog),
          matching: find.byType(TextFormField),
        )
        .first;

    await tester.enterText(name, 'Friday Night Blitz');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(_railStep(tester), LaunchStep.prizes);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(_railStep(tester), LaunchStep.sponsorship);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the wizard draws its own rail, and a passed dot answers a tap', (
    tester,
  ) async {
    // The page's rail is behind the wizard's modal barrier, where a click only
    // dismisses the wizard — so the wizard carries the rail itself.
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository, createUseCase: _FakeCreateTournament());

    // Before the wizard opens the page's rail is the only one, keyed.
    expect(find.byKey(E2eKeys.launchRailStep(3)), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    final dialog = find.byType(TournamentCreateDialog);

    Finder dot(int number) => find.descendant(
      of: dialog,
      matching: find.byKey(E2eKeys.launchRailStep(number)),
    );

    // One set of keys on screen while the wizard is up, and it is the wizard's.
    for (final number in Iterable<int>.generate(7, (i) => i + 1)) {
      expect(find.byKey(E2eKeys.launchRailStep(number)), findsOneWidget);
      expect(dot(number), findsOneWidget);
    }

    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextFormField)).first,
      'Friday Night Blitz',
    );
    await tester.pumpAndSettle();

    for (final _ in Iterable<int>.generate(2)) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }

    expect(_railStep(tester), LaunchStep.sponsorship);

    // A real tap on the prizes dot (3 of 7) goes back to that step.
    await tester.tap(dot(3));
    await tester.pumpAndSettle();

    expect(dialog, findsOneWidget);
    expect(find.text('Prizes & money'), findsOneWidget);
    expect(_railStep(tester), LaunchStep.prizes);

    // The second dot goes back to the pre-flight: the wizard closes, and only
    // that route. A routed dialog's header is laid out against the host window
    // on this Flutter (3.44), so a dot the layout puts off the test view
    // cannot be tapped — the wiring a tap runs is invoked instead.
    tester
        .widget<LaunchStepper>(
          find.descendant(
            of: find.byType(TournamentCreateDialog),
            matching: find.byType(LaunchStepper),
          ),
        )
        .onStepTap
        ?.call(LaunchStep.format);
    await tester.pumpAndSettle();

    expect(dialog, findsNothing);
    expect(find.byType(BrandLaunchPage), findsOneWidget);
    expect(_railStep(tester), LaunchStep.brand);
    expect(find.text('Continue to the wizard'), findsOneWidget);
  });

  testWidgets('the current and later dots in the wizard do nothing', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository, createUseCase: _FakeCreateTournament());

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    final dialog = find.byType(TournamentCreateDialog);

    for (final number in [2, 4]) {
      await tester.tap(
        find.descendant(
          of: dialog,
          matching: find.byKey(E2eKeys.launchRailStep(number)),
        ),
      );
      await tester.pumpAndSettle();
    }

    expect(dialog, findsOneWidget);
    expect(_railStep(tester), LaunchStep.format);
  });

  testWidgets('backing out of the wizard puts the rail back on the brand', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository, createUseCase: _FakeCreateTournament());

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    expect(_railStep(tester), LaunchStep.format);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(_railStep(tester), LaunchStep.brand);
  });

  testWidgets('backing out of the wizard leaves the pre-flight standing', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextBudget = _spendable();

    await _pump(tester, repository, createUseCase: _FakeCreateTournament());

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Your tournament is live'), findsNothing);
    expect(find.text('Continue to the wizard'), findsOneWidget);
  });

  testWidgets(
    'a contribution below the brand floor is refused before the wizard',
    (tester) async {
      final repository = FakeSponsorRepository()
        ..nextBudget = const BrandBudget(
          heldBy: 'm.lindqvist',
          isMoneyEnabled: true,
          minEventBoost: 50,
          maxEventBoost: 25000,
        );

      await _pump(tester, repository);

      await tester.enterText(find.byType(TextFormField), '10');
      await tester.tap(find.text('Continue to the wizard'));
      await tester.pumpAndSettle();

      expect(find.textContaining('At least ◎50'), findsOneWidget);
    },
  );

  testWidgets('a contribution above the brand ceiling is refused too', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
        minEventBoost: 50,
        maxEventBoost: 500,
      );

    await _pump(tester, repository);

    await tester.enterText(find.byType(TextFormField), '900');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    expect(find.textContaining('At most ◎500 per event'), findsOneWidget);
  });

  testWidgets('a brand nobody is billing cannot start a launch at all', (
    tester,
  ) async {
    // The wizard would refuse it at the end; refusing here says why.
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(members: const [])
      ..nextBudget = const BrandBudget(isMoneyEnabled: true);

    await _pump(tester, repository);

    expect(find.textContaining('Nobody is set to be billed'), findsOneWidget);

    // Behaviour, not the widget's internals: tapping opens nothing.
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Continue to the wizard'), findsOneWidget);
  });

  testWidgets('a brand that cannot spend is told so', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(status: .pendingReview)
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
      );

    await _pump(tester, repository);

    expect(find.textContaining('cannot fund an event yet'), findsOneWidget);
  });

  testWidgets('with brand money off the pre-flight says nothing is escrowed', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(heldBy: 'm.lindqvist');

    await _pump(tester, repository);

    expect(find.textContaining('switched off here'), findsOneWidget);
  });
}
