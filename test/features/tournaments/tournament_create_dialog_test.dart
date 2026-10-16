import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/create_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

import '../sponsor/sponsor_fakes.dart';
import 'tournament_fixtures.dart';

/// Answers the wizard's one write when the test says so, not before: the
/// dialog's locked state exists only between the tap and the answer, and a
/// use case that answers at once would never let a test see it.
class _FakeCreateTournament implements CreateTournamentUseCase {
  final List<Completer<Tournament>> answers = [];

  /// The call the dialog is waiting on right now.
  Completer<Tournament> get pending => answers.last;

  @override
  Future<Tournament> call(TournamentDraft draft) {
    final answer = Completer<Tournament>();

    answers.add(answer);

    return answer.future;
  }

  /// Nothing left hanging: a call still unanswered when a failed test tears
  /// down keeps the dialog's route pending, and the runner sits on it for
  /// minutes before giving up.
  void settle() {
    for (final answer in answers.where((a) => !a.isCompleted)) {
      answer.complete(tournamentFixture());
    }
  }
}

DioException _refused(Map<String, dynamic> body, {int statusCode = 400}) {
  final request = RequestOptions(path: '/tournaments');

  return DioException(
    requestOptions: request,
    response: Response<dynamic>(
      requestOptions: request,
      statusCode: statusCode,
      data: body,
    ),
  );
}

/// Opens the wizard over a fake that answers on demand, and hands back the
/// wizard's own controller so a test can shape the draft behind it.
Future<TournamentCreateController> _open(
  WidgetTester tester,
  _FakeCreateTournament create, {
  bool closesOnCreate = false,
  List<BrandSummary>? brands,
  FakeSponsorRepository? sponsorRepository,
}) async {
  tester.view.physicalSize = const Size(1000, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // Nobody is signed in, so the sponsor step lists no brands and the
        // wizard walks to the review with nothing but a name.
        currentUserProvider.overrideWith((ref) async => null),
        createTournamentUseCaseProvider.overrideWith((ref) => create),
        // The deposit dialog a short wallet is offered reads these; with no
        // network it draws its empty state, which is all the test needs.
        walletNetworksProvider.overrideWith((ref) async => const []),
        walletActiveDepositIntentsProvider.overrideWith(
          (ref) async => const [],
        ),
        if (brands != null)
          myBrandsProvider.overrideWith((ref) async => brands),
        if (sponsorRepository != null)
          sponsorRepositoryProvider.overrideWith((ref) => sponsorRepository),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showTournamentCreateDialog(
                  context,
                  closesOnCreate: closesOnCreate,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();

  final controller = ProviderScope.containerOf(
    tester.element(find.byType(TournamentCreateDialog)),
  ).read(tournamentCreateControllerProvider.notifier);

  controller.setName('Friday Night Blitz');

  await tester.pumpAndSettle();

  return controller;
}

/// Format → prizes → sponsorship → rules → review.
Future<void> _toReview(WidgetTester tester) async {
  for (final _ in Iterable<int>.generate(4)) {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }
}

Finder get _dialog => find.byType(TournamentCreateDialog);

Finder get _cta =>
    find.descendant(of: _dialog, matching: find.byType(GoldButton));

Finder get _spinner =>
    find.descendant(of: _cta, matching: find.byType(CircularProgressIndicator));

/// The CTA's tap target, whose semantics node is the one a screen reader
/// lands on: the label and the button's actions merge into it.
Finder get _ctaTap =>
    find.descendant(of: _cta, matching: find.byType(GestureDetector));

/// Taps the CTA and lets the spinner start. Pumped by duration rather than
/// settled: the spinner is animating for as long as the call is pending, and
/// a settle would wait for it forever.
Future<void> _submit(WidgetTester tester) async {
  await tester.tap(_cta);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// The footer's Back button's tap target: null when the button is locked.
VoidCallback? _backOnTap(WidgetTester tester) => tester
    .widget<GestureDetector>(
      find
          .ancestor(
            of: find.text(t.tournaments.wizard.back),
            matching: find.byType(GestureDetector),
          )
          .first,
    )
    .onTap;

Future<void> _pressEscape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _tapBarrier(WidgetTester tester) async {
  // The dialog is inset 24 from every edge: the corner is barrier.
  await tester.tapAt(const Offset(5, 5));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Runs [body] with the fake, then answers whatever it left unanswered and
/// closes the dialog if it is still up — on a failed expectation too. A test
/// that ends with the wizard open and a call pending hangs the runner for
/// minutes before it gives up on the route.
Future<void> _run(
  WidgetTester tester,
  Future<void> Function(_FakeCreateTournament create) body,
) async {
  final create = _FakeCreateTournament();

  try {
    await body(create);
  } finally {
    create.settle();
    await tester.pump();

    if (_dialog.evaluate().isNotEmpty) {
      Navigator.of(tester.element(_dialog)).pop();
      await tester.pumpAndSettle();
    }
  }
}

void main() {
  testWidgets('a coded refusal is said in the organizer\'s words, inline', (
    tester,
  ) async {
    await _run(tester, (create) async {
      await _open(tester, create);
      await _toReview(tester);
      await _submit(tester);

      create.pending.completeError(
        _refused({
          'error': 'SPONSOR_BOOST_ABOVE_MAX',
          'message': 'NORDWING cannot contribute more than 1000 to one event',
        }),
      );
      await tester.pumpAndSettle();

      // The sentence is the client's own, not the server's, and it sits in
      // the wizard's footer: the organizer is still on the review step with
      // everything they typed, and can fix the number and try again.
      expect(_dialog, findsOneWidget);
      expect(
        find.descendant(
          of: _dialog,
          matching: find.text(t.tournaments.createRefused.sponsorBoostAboveMax),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      expect(find.textContaining('NORDWING cannot contribute'), findsNothing);

      // Unlocked again: the CTA is a label, and Back is a button.
      expect(_spinner, findsNothing);
      expect(_backOnTap(tester), isNotNull);

      // The control for the locked case below: unlocked, Escape closes it.
      await _pressEscape(tester);
      await tester.pumpAndSettle();

      expect(_dialog, findsNothing);
    });
  });

  testWidgets(
    'a wallet that is short is offered the deposit, over the wizard',
    (tester) async {
      await _run(tester, (create) async {
        await _open(tester, create);
        await _toReview(tester);
        await _submit(tester);

        create.pending.completeError(
          _refused({
            'error': 'TOURNAMENT_INSUFFICIENT_FUNDS',
            'message': 'Not enough money to fund the prize',
          }),
        );
        await tester.pumpAndSettle();

        // The sentence names the fix, and the fix is a button beside it.
        expect(
          find.text(t.tournaments.createRefused.insufficientFunds),
          findsOneWidget,
        );

        final topUp = find.text(t.tournaments.wizard.review.topUp);

        expect(topUp, findsOneWidget);

        await tester.tap(topUp);
        await tester.pumpAndSettle();

        // Over the wizard, not instead of it: the draft is still there for
        // the next attempt once the money has landed.
        expect(find.byType(WalletDepositDialog), findsOneWidget);
        expect(_dialog, findsOneWidget);

        Navigator.of(tester.element(find.byType(WalletDepositDialog))).pop();
        await tester.pumpAndSettle();

        expect(find.byType(WalletDepositDialog), findsNothing);
        expect(_dialog, findsOneWidget);
        expect(topUp, findsOneWidget);
      });
    },
  );

  testWidgets('a refusal a deposit does not fix offers no deposit', (
    tester,
  ) async {
    await _run(tester, (create) async {
      await _open(tester, create);
      await _toReview(tester);
      await _submit(tester);

      create.pending.completeError(
        _refused({
          'error': 'SPONSOR_INSUFFICIENT_FUNDS',
          'message': 'NORDWING does not have enough to fund the contribution',
        }),
      );
      await tester.pumpAndSettle();

      // The brand's wallet is short, not the organizer's: topping up their
      // own would fix nothing, so nothing offers it.
      expect(
        find.text(t.tournaments.createRefused.sponsorInsufficientFunds),
        findsOneWidget,
      );
      expect(find.text(t.tournaments.wizard.review.topUp), findsNothing);
    });
  });

  testWidgets(
    'a campaign that is gone comes off the draft, and is read again',
    (tester) async {
      final repository = FakeSponsorRepository();

      await _run(tester, (create) async {
        final controller = await _open(
          tester,
          create,
          brands: [brandSummaryFixture()],
          sponsorRepository: repository,
        );

        // The launch page's pre-flight: brand and campaign seeded before the
        // wizard opened. Somebody is reading the campaigns behind the modal.
        controller
          ..selectSponsorBrand(
            sponsorId: 42,
            name: 'NORDWING',
            logoUrl: null,
            accent: '#c9d645',
          )
          ..setSponsorCampaign(7);

        final container = ProviderScope.containerOf(tester.element(_dialog));
        final campaigns = container.listen(
          brandCampaignsProvider('nordwing'),
          (_, _) {},
        );

        addTearDown(campaigns.close);
        await tester.pumpAndSettle();

        expect(repository.campaignsCalls, 1);

        await _toReview(tester);
        await _submit(tester);

        create.pending.completeError(
          _refused({
            'error': 'SPONSOR_CAMPAIGN_NOT_LIVE',
            'message': 'That campaign is not running',
          }, statusCode: 403),
        );
        await tester.pumpAndSettle();

        // What the server documents as the client's move: the stale campaign
        // is off the draft — the next attempt is the brand's own budget — and
        // whoever shows the campaigns has been told to look again.
        expect(controller.state.campaignId, isNull);
        expect(controller.state.sponsorId, 42);
        expect(repository.campaignsCalls, 2);
        expect(
          find.text(t.tournaments.createRefused.sponsorCampaignNotLive),
          findsOneWidget,
        );
      });
    },
  );

  testWidgets('a refusal the client has no sentence for keeps the server\'s', (
    tester,
  ) async {
    await _run(tester, (create) async {
      await _open(tester, create);
      await _toReview(tester);
      await _submit(tester);

      create.pending.completeError(
        _refused({'message': 'The start must be at least an hour away'}),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          t.tournaments.errors.createWithReason(
            reason: 'The start must be at least an hour away',
          ),
        ),
        findsOneWidget,
      );
      expect(_dialog, findsOneWidget);
    });
  });

  testWidgets('a failure with no body at all is still explained', (
    tester,
  ) async {
    await _run(tester, (create) async {
      await _open(tester, create);
      await _toReview(tester);
      await _submit(tester);

      create.pending.completeError(Exception('offline'));
      await tester.pumpAndSettle();

      expect(find.text(t.tournaments.errors.create), findsOneWidget);
      expect(_dialog, findsOneWidget);
    });
  });

  testWidgets(
    'the player\'s own limit is the responsible feature\'s sentence',
    (tester) async {
      await _run(tester, (create) async {
        await _open(tester, create);
        await _toReview(tester);
        await _submit(tester);

        create.pending.completeError(
          _refused({
            'error': 'RG_TIMEOUT_ACTIVE',
            'message': 'x',
          }, statusCode: 423),
        );
        await tester.pumpAndSettle();

        expect(find.text(t.responsible.refused.timeoutActive), findsOneWidget);
      });
    },
  );

  testWidgets('while it posts, the dialog is locked', (tester) async {
    // Released before the test ends, not in a tear-down: the binding checks
    // for a live handle before tear-downs run.
    final semantics = tester.ensureSemantics();

    try {
      await _run(tester, (create) async {
        await _open(tester, create);
        await _toReview(tester);

        final labelBefore = tester.getSize(_cta);

        await _submit(tester);

        // The CTA spins where its label was, and keeps the label's width: a
        // button that shrinks to a spinner shifts the whole footer.
        expect(_spinner, findsOneWidget);
        expect(tester.getSize(_cta), labelBefore);
        expect(create.answers, hasLength(1));

        // Unseen is not unnamed: a screen reader still hears which button this
        // is, and that it cannot be pressed right now.
        expect(
          tester.getSemantics(_ctaTap),
          isSemantics(
            label: t.tournaments.wizard.review.createFree,
            hasEnabledState: true,
            isEnabled: false,
          ),
        );

        // Back is locked, and so are the two ways out that bypass the buttons.
        expect(_backOnTap(tester), isNull);

        await _pressEscape(tester);

        expect(_dialog, findsOneWidget);

        await _tapBarrier(tester);

        expect(_dialog, findsOneWidget);

        // A second tap on the CTA does not post twice.
        await tester.tap(_cta, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));

        expect(create.answers, hasLength(1));

        create.pending.complete(tournamentFixture());
        await tester.pumpAndSettle();

        // Created: the wizard's own last step, and the lock is gone with it.
        expect(find.text(t.tournaments.wizard.created.title), findsOneWidget);
        expect(_spinner, findsNothing);
      });
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('a caller that closes on create gets the id', (tester) async {
    await _run(tester, (create) async {
      await _open(tester, create, closesOnCreate: true);
      await _toReview(tester);
      await _submit(tester);

      expect(_spinner, findsOneWidget);

      create.pending.complete(tournamentFixture());
      await tester.pumpAndSettle();

      expect(_dialog, findsNothing);
    });
  });

  testWidgets('the sentence goes on the next try, and when the step changes', (
    tester,
  ) async {
    await _run(tester, (create) async {
      await _open(tester, create);
      await _toReview(tester);
      await _submit(tester);

      create.pending.completeError(
        _refused({
          'error': 'TOURNAMENT_DAILY_QUOTA',
          'message': 'x',
        }, statusCode: 429),
      );
      await tester.pumpAndSettle();

      final sentence = find.text(t.tournaments.createRefused.dailyQuota);

      expect(sentence, findsOneWidget);

      // A second attempt clears the slate as it starts, not once it is
      // answered — asserted while the call is still out, with the organizer
      // on the same step, so nothing but the attempt can have removed it.
      await _submit(tester);

      expect(sentence, findsNothing);
      expect(create.answers, hasLength(2));

      create.pending.completeError(
        _refused({
          'error': 'SPONSOR_CAMPAIGN_CHANGED',
          'message': 'x',
        }, statusCode: 409),
      );
      await tester.pumpAndSettle();

      final second = find.text(t.tournaments.createRefused.campaignChanged);

      expect(second, findsOneWidget);

      // Back to the rules and forward again: a sentence about the last
      // attempt must not follow the organizer around the wizard.
      await tester.tap(find.text(t.tournaments.wizard.back));
      await tester.pumpAndSettle();

      expect(second, findsNothing);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(second, findsNothing);
    });
  });

  testWidgets('a step asked for from outside moves the open wizard there', (
    tester,
  ) async {
    // The brand launch page keeps a rail behind the modal; a tap on a passed
    // dot reaches the wizard through this request and nothing else.
    await _run(tester, (create) async {
      await _open(tester, create);
      await _toReview(tester);

      expect(find.text(t.tournaments.wizard.format.title), findsNothing);

      final container = ProviderScope.containerOf(tester.element(_dialog));

      container.read(tournamentWizardRequestProvider.notifier).ask(.prizes);
      await tester.pumpAndSettle();

      expect(find.text(t.tournaments.wizard.prizes.title), findsOneWidget);
      // Answered once: the request is spent, not left to fire again.
      expect(container.read(tournamentWizardRequestProvider), isNull);
    });
  });
}
