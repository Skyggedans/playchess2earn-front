import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/enums/account_lock_kind.dart';
import 'package:playchess2earn/src/features/user/presentation/pages/lockout_page.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _caseId = 1531;

User _lockedUser({
  DateTime? lockedAt,
  DateTime? lockedUntil,
  int? caseId = _caseId,
  AccountLockKind? kind,
}) => User(
  id: 7,
  email: 'a@example.com',
  nickname: 'winged004',
  lock: AccountLock(
    reason: 'Engine assistance confirmed by Tribunal',
    lockedAt: lockedAt ?? DateTime(2026, 6, 12, 21, 40),
    lockedUntil: lockedUntil,
    caseId: caseId,
    kind: kind,
  ),
);

/// The case's game from the accused's side, as the archive row carries it.
TribunalCaseGame _game({int roundNumber = 1}) => TribunalCaseGame(
  gameId: 'g-4087',
  roundNumber: roundNumber,
  opponentNickname: 'frosted_bishop',
  timeBase: 300000,
  timeIncrement: 0,
  stake: 10,
  playedAt: DateTime(2026, 6, 11, 20, 5),
);

TribunalResolvedCase _resolved({
  String? evidence,
  String? gameId,
  TribunalCaseGame? game,
}) => TribunalResolvedCase(
  id: _caseId,
  type: .engineAssistance,
  title: 'Engine assistance',
  accused: 'winged004',
  resolvedAt: DateTime(2026, 6, 12, 21, 40),
  verdict: .guilty,
  penaltySummary: '−40 reputation · winnings from the flagged games returned',
  evidence: evidence,
  gameId: gameId,
  game: game,
  agree: 4,
  total: 5,
  panel: const [
    TribunalPanelist(
      nickname: 'kingslayer_x',
      accuracyPct: 97,
      vote: .guilty,
      rationale: 'Engine match stays above 95% even out of book.',
    ),
    TribunalPanelist(
      nickname: 'endgame_owl',
      accuracyPct: 88,
      vote: .abstain,
      rationale: 'I played the accused in a club match last month.',
    ),
  ],
);

/// The lockout behind a real router — its buttons navigate — with the three
/// reads it makes: the case, the appeal state (which carries what the case
/// took) and the balance.
Future<void> _pump(
  WidgetTester tester, {
  required User user,
  TribunalResolvedCase? resolved,
  Object? caseError,
  bool hasAppeal = false,
  double availableUsd = 69.5,
  double? clawedBack,
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const LockoutPage()),
      GoRoute(path: '/appeal', builder: (_, _) => const Text('appeal screen')),
      GoRoute(
        path: '/wallet/withdraw',
        builder: (_, _) => const Text('withdrawal form'),
      ),
      GoRoute(
        path: '/wallet/history',
        builder: (_, _) => const Text('wallet history'),
      ),
      GoRoute(
        path: '/:id',
        builder: (_, state) => Text(
          'game ${state.pathParameters['id']} '
          'round ${state.uri.queryParameters['round']}',
        ),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        archivedCaseProvider(_caseId).overrideWith(
          (ref) => caseError != null
              ? Future<TribunalResolvedCase>.error(caseError)
              : Future.value(resolved ?? _resolved()),
        ),
        appealStateProvider(_caseId).overrideWith(
          (ref) => Future.value(
            AppealState(
              originalCaseId: _caseId,
              canAppeal: !hasAppeal,
              minStatementChars: 40,
              appealCaseId: hasAppeal ? 1600 : null,
              appealStatus: hasAppeal ? TribunalCaseStatus.open : null,
              clawedBack: clawedBack,
            ),
          ),
        ),
        walletBalanceProvider.overrideWith(
          (ref) => Future.value(
            WalletBalance(
              availableUsd: availableUsd,
              pendingUsd: 0,
              currency: 'USD',
            ),
          ),
        ),
      ],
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
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  // The page is taller than the test viewport, so scroll the control into
  // view before tapping it.
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the headline and the case reference', (tester) async {
    await _pump(tester, user: _lockedUser());

    expect(find.text('Your account is locked'), findsOneWidget);
    expect(find.text('case #1531'), findsOneWidget);
    expect(find.text('CONFIRMED 4 OF 5'), findsOneWidget);
  });

  testWidgets('a null term reads as permanent', (tester) async {
    await _pump(tester, user: _lockedUser());

    expect(find.text('Locked permanently'), findsOneWidget);
    expect(
      find.text('Can only be lifted by a successful appeal.'),
      findsOneWidget,
    );
  });

  testWidgets('a future term reads as a date that lifts itself', (
    tester,
  ) async {
    await _pump(
      tester,
      user: _lockedUser(
        lockedUntil: DateTime.now().add(const Duration(days: 30)),
      ),
    );

    expect(find.textContaining('Locked until'), findsOneWidget);
    expect(find.textContaining('unlocks automatically'), findsOneWidget);
    expect(find.text('Locked permanently'), findsNothing);
  });

  /// The caption names the term the panel gave, not what is left of it: on
  /// day ten of a thirty-day lock, "20 days from the verdict" reads as a
  /// twenty-day sentence that the date beside it contradicts.
  testWidgets('a timed term counts the whole term from the verdict', (
    tester,
  ) async {
    final lockedAt = DateTime.now().subtract(const Duration(days: 10));

    await _pump(
      tester,
      user: _lockedUser(
        lockedAt: lockedAt,
        lockedUntil: lockedAt.add(const Duration(days: 30)),
      ),
    );

    expect(
      find.text('30 days from the verdict — unlocks automatically.'),
      findsOneWidget,
    );
  });

  // The one piece of real local state on the page (a HookWidget's useState).
  testWidgets('the panel is hidden until the expander is tapped', (
    tester,
  ) async {
    await _pump(tester, user: _lockedUser());

    expect(find.text('kingslayer_x'), findsNothing);

    final expander = find.textContaining('See the full verdict');

    // The page is taller than the test viewport, so scroll the control into
    // view before tapping it.
    await tester.ensureVisible(expander);
    await tester.pumpAndSettle();
    await tester.tap(expander);
    await tester.pumpAndSettle();

    expect(find.text('kingslayer_x'), findsOneWidget);
    expect(find.text('GUILTY'), findsOneWidget);
  });

  /// Standing aside is neither verdict, and on the screen of the person the
  /// verdict is about it must not read as a vote for them.
  testWidgets('an abstaining reviewer reads as abstained', (tester) async {
    await _pump(tester, user: _lockedUser());

    final expander = find.textContaining('See the full verdict');

    await tester.ensureVisible(expander);
    await tester.pumpAndSettle();
    await tester.tap(expander);
    await tester.pumpAndSettle();

    expect(find.text('endgame_owl'), findsOneWidget);
    expect(find.text('ABSTAINED'), findsOneWidget);
    expect(find.text('NOT GUILTY'), findsNothing);
  });

  testWidgets('the evidence is rendered verbatim', (tester) async {
    await _pump(
      tester,
      user: _lockedUser(),
      resolved: _resolved(
        evidence: 'Average engine match 96% across 4 recent rated games',
      ),
    );

    expect(
      find.text('Average engine match 96% across 4 recent rated games'),
      findsOneWidget,
    );
  });

  // Honest degradation: no evidence and no game means we say so rather than
  // invent the mockup's three-row flagged-games table.
  testWidgets(
    'a case with no evidence and no game says so, inventing nothing',
    (tester) async {
      await _pump(tester, user: _lockedUser(), resolved: _resolved());

      expect(
        find.text('The panel’s evidence isn’t recorded on this case.'),
        findsOneWidget,
      );
      expect(find.textContaining('engine match'), findsNothing);
    },
  );

  testWidgets('the lockout carries its end-to-end key', (tester) async {
    await _pump(tester, user: _lockedUser());

    expect(find.byKey(E2eKeys.lockout), findsOneWidget);
  });

  group("the case's game", () {
    /// The mockup's flagged-games table, for the one game a case carries:
    /// who, at what clock, for what stake. No engine match: it is not on the
    /// row, and it is not the accused's to argue with game by game.
    testWidgets('is one row with what was played and for what', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        resolved: _resolved(gameId: 'g-4087', game: _game()),
      );

      expect(find.text('game #g-4087'), findsOneWidget);
      expect(find.text('vs frosted_bishop · 5+0'), findsOneWidget);
      expect(find.text(r'stake $10.00'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets("Replay opens the game on the case's round", (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        resolved: _resolved(gameId: 'g-4087', game: _game(roundNumber: 2)),
      );

      final replay = find.byKey(E2eKeys.lockoutReplay);

      expect(
        find.descendant(of: replay, matching: find.text('Replay →')),
        findsOneWidget,
      );

      await _tap(tester, replay);

      expect(find.text('game g-4087 round 2'), findsOneWidget);
    });

    /// A backend that sends the id but not the row still gets the reference,
    /// and no link that would promise more than it can show.
    testWidgets('without its details the bare reference stays', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        resolved: _resolved(gameId: 'g-4087'),
      );

      expect(find.text('game #g-4087'), findsOneWidget);
      expect(find.text('Replay →'), findsNothing);
    });
  });

  group('the money card', () {
    /// Real figures, without a ledger split nobody can source: deposits and
    /// clean winnings are one withdrawable sum, the available balance.
    testWidgets("shows what is the player's to withdraw", (tester) async {
      await _pump(tester, user: _lockedUser(), availableUsd: 69.5);

      expect(find.text('Where your money is'), findsOneWidget);
      expect(find.text(r'available $69.50'), findsOneWidget);
      expect(find.text('Yours to withdraw'), findsOneWidget);
      expect(find.text(r'$69.50'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(E2eKeys.lockoutWithdraw),
          matching: find.text(r'Withdraw $69.50 →'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('names what the case took', (tester) async {
      await _pump(tester, user: _lockedUser(), clawedBack: 17);

      expect(find.text('Taken for the case'), findsOneWidget);
      expect(find.text(r'$17.00'), findsOneWidget);
    });

    testWidgets('a case that took nothing has no taken row', (tester) async {
      await _pump(tester, user: _lockedUser());

      expect(find.text('Taken for the case'), findsNothing);
    });

    /// "A lock never traps what's yours" is a button now, not a sentence.
    testWidgets('Withdraw opens the withdrawal form', (tester) async {
      await _pump(tester, user: _lockedUser());

      await _tap(tester, find.byKey(E2eKeys.lockoutWithdraw));

      expect(find.text('withdrawal form'), findsOneWidget);
    });

    /// Nothing is frozen and nothing ever was: the case's money is taken at
    /// the verdict and paid to the opponent, and an appeal that wins gets it
    /// back from the platform. Pinned, because a promised freeze on the one
    /// screen about somebody's money is the worst place to be wrong.
    testWidgets('says the money was taken at the verdict, never frozen', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser(), clawedBack: 17);

      expect(
        find.textContaining(RegExp('frozen', caseSensitive: false)),
        findsNothing,
      );
      expect(find.textContaining('when the verdict was given'), findsOneWidget);
    });
  });

  /// What the lock leaves of the wallet, by its kind (EG-782).
  group('the lock kind', () {
    testWidgets(
      'a freeze says the wallet stays open and links to the history and the '
      'withdrawal',
      (tester) async {
        await _pump(tester, user: _lockedUser(kind: .freeze));

        expect(find.text('Your wallet stays open'), findsOneWidget);
        expect(find.byKey(E2eKeys.lockoutHistory), findsOneWidget);
        expect(find.byKey(E2eKeys.lockoutWithdraw), findsOneWidget);
        expect(find.textContaining(supportEmail), findsNothing);
      },
    );

    testWidgets('the freeze notice opens the wallet history', (tester) async {
      await _pump(tester, user: _lockedUser(kind: .freeze));

      await _tap(tester, find.byKey(E2eKeys.lockoutHistory));

      expect(find.text('wallet history'), findsOneWidget);
    });

    testWidgets(
      'a ban says the wallet is closed, offers no withdrawal or history, and '
      'names the support address to write to',
      (tester) async {
        await _pump(tester, user: _lockedUser(kind: .ban));

        expect(find.text('Your wallet is closed'), findsOneWidget);
        expect(find.textContaining(supportEmail), findsWidgets);
        expect(find.byKey(E2eKeys.lockoutContact), findsOneWidget);
        expect(find.byKey(E2eKeys.lockoutWithdraw), findsNothing);
        expect(find.byKey(E2eKeys.lockoutHistory), findsNothing);
        expect(find.text('Where your money is'), findsNothing);
      },
    );

    // A server that predates the kind still lets every lock withdraw, so the
    // screen stays as it was: the money card, and no notice either way.
    testWidgets('a lock without a kind keeps the money card and no notice', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser());

      expect(find.text('Where your money is'), findsOneWidget);
      expect(find.byKey(E2eKeys.lockoutWithdraw), findsOneWidget);
      expect(find.text('Your wallet stays open'), findsNothing);
      expect(find.text('Your wallet is closed'), findsNothing);
    });
  });

  // penaltySummary lies ("7-day chat mute" -- no mute exists; "winnings
  // returned" -- no wallet). It is required on the wire and so cannot be absent
  // from the payload; this pins its absence from the SCREEN.
  testWidgets('the lying penalty summary is not rendered', (tester) async {
    await _pump(tester, user: _lockedUser());

    expect(
      find.textContaining('winnings from the flagged games returned'),
      findsNothing,
    );
  });

  // The CTA used to be deliberately inert, because the appeal flow did not
  // exist and every destination under the takeover was unreachable. It exists
  // now, and `/appeal` is full-bleed precisely so the gate lets it through.
  testWidgets('the appeal button opens the appeal flow', (tester) async {
    await _pump(tester, user: _lockedUser());

    final cta = find.byKey(E2eKeys.appealEntry);

    expect(
      find.descendant(of: cta, matching: find.text('Submit an appeal →')),
      findsOneWidget,
    );

    // The actions card sits at the bottom of a long scroll, like the rules
    // button below.
    await tester.ensureVisible(cta);
    await tester.pumpAndSettle();
    await tester.tap(cta);
    await tester.pumpAndSettle();

    expect(find.text('appeal screen'), findsOneWidget);
  });

  /// The same page reads as a status screen once an appeal exists, so offering
  /// "an appeal" a second time would be a lie.
  testWidgets('the CTA becomes a status link once an appeal is filed', (
    tester,
  ) async {
    await _pump(tester, user: _lockedUser(), hasAppeal: true);

    expect(find.text('Appeal status →'), findsOneWidget);
    expect(find.text('Submit an appeal →'), findsNothing);
  });

  /// A locked player must always have somewhere to go. The appeal screen is the
  /// honest place to say "there is no case here", not this button.
  testWidgets('a lock with no case still offers the appeal route', (
    tester,
  ) async {
    await _pump(tester, user: _lockedUser(caseId: null));

    final gesture = tester.widget<GestureDetector>(
      find
          .ancestor(
            of: find.text('Submit an appeal →'),
            matching: find.byType(GestureDetector),
          )
          .first,
    );

    expect(gesture.onTap, isNotNull);
  });

  testWidgets('the rules button opens the fair-play dialog', (tester) async {
    await _pump(tester, user: _lockedUser());

    final rules = find.text('Open the rules →');

    await tester.ensureVisible(rules);
    await tester.pumpAndSettle();
    await tester.tap(rules);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
  });

  // A lock with no case still locks the account: the page must render.
  testWidgets(
    'a lock with no case omits the verdict card and renders the rest',
    (tester) async {
      await _pump(tester, user: _lockedUser(caseId: null));

      expect(find.text('Your account is locked'), findsOneWidget);
      expect(find.text('What happened'), findsNothing);
      expect(find.text('Where your money is'), findsOneWidget);
    },
  );

  // Someone whose case row vanished must still be told they are locked.
  testWidgets('a failed case load still renders the page', (tester) async {
    await _pump(tester, user: _lockedUser(), caseError: Exception('boom'));

    expect(find.text('Your account is locked'), findsOneWidget);
    expect(find.text('Couldn’t load the case.'), findsOneWidget);
  });
}
