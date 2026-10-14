import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/pages/lockout_page.dart';

const _caseId = 1531;

User _lockedUser({
  DateTime? lockedAt,
  DateTime? lockedUntil,
  int? caseId = _caseId,
}) => User(
  id: 7,
  email: 'a@example.com',
  nickname: 'winged004',
  lock: AccountLock(
    reason: 'Engine assistance confirmed by Tribunal',
    lockedAt: lockedAt ?? DateTime(2026, 6, 12, 21, 40),
    lockedUntil: lockedUntil,
    caseId: caseId,
  ),
);

TribunalResolvedCase _resolved({String? evidence, String? gameId}) =>
    TribunalResolvedCase(
      id: _caseId,
      type: .engineAssistance,
      title: 'Engine assistance',
      accused: 'winged004',
      resolvedAt: DateTime(2026, 6, 12, 21, 40),
      verdict: .guilty,
      penaltySummary:
          '−40 reputation · winnings from the flagged games returned',
      evidence: evidence,
      gameId: gameId,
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

Future<void> _pump(
  WidgetTester tester, {
  required User user,
  TribunalResolvedCase? resolved,
  Object? caseError,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        archivedCaseProvider(_caseId).overrideWith(
          (ref) => caseError != null
              ? Future<TribunalResolvedCase>.error(caseError)
              : Future.value(resolved ?? _resolved()),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const LockoutPage(),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// As [_pump], but behind a real router: the appeal CTA navigates, and a plain
/// [MaterialApp] has no [GoRouter] for it to navigate with.
Future<void> _pumpRouted(
  WidgetTester tester, {
  required User user,
  bool hasAppeal = false,
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const LockoutPage()),
      GoRoute(path: '/appeal', builder: (_, _) => const Text('appeal screen')),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        archivedCaseProvider(
          _caseId,
        ).overrideWith((ref) => Future.value(_resolved())),
        appealStateProvider(_caseId).overrideWith(
          (ref) => Future.value(
            AppealState(
              originalCaseId: _caseId,
              canAppeal: !hasAppeal,
              minStatementChars: 40,
              appealCaseId: hasAppeal ? 1600 : null,
              appealStatus: hasAppeal ? TribunalCaseStatus.open : null,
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

  // The regression test for "we do not invent balances": there is no wallet, so
  // the money card must state rules and show no figures.
  testWidgets('the money card shows rules but no amounts', (tester) async {
    await _pump(tester, user: _lockedUser());

    expect(find.text('Where your money is'), findsOneWidget);
    expect(find.text('AT STAKE'), findsOneWidget);
    expect(find.text('WITHDRAW ANY TIME'), findsNWidgets(2));
    expect(find.byType(CoinAmount), findsNothing);
    expect(find.textContaining(RegExp(r'\d+\.\d\d')), findsNothing);
  });

  /// The card used to say the disputed winnings were "Frozen" and "on hold".
  /// Nothing is frozen: `UserBalance` has available and pending, and a convicted
  /// player can spend those winnings while the case is appealable — the platform
  /// recovers what it can afterwards and covers the rest. Pinned, because a
  /// promise of a freeze on the one screen about somebody's money is the worst
  /// place to be wrong.
  testWidgets('the money card claims no freeze it does not perform', (
    tester,
  ) async {
    await _pump(tester, user: _lockedUser());

    expect(find.textContaining('nothing is frozen'), findsOneWidget);
    expect(find.text('FROZEN'), findsNothing);
    expect(find.textContaining('unfreezes'), findsNothing);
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
    await _pumpRouted(tester, user: _lockedUser());

    final cta = find.text('Submit an appeal →');

    expect(cta, findsOneWidget);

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
    await _pumpRouted(tester, user: _lockedUser(), hasAppeal: true);

    expect(find.text('Appeal status →'), findsOneWidget);
    expect(find.text('Submit an appeal →'), findsNothing);
  });

  /// A locked player must always have somewhere to go. The appeal screen is the
  /// honest place to say "there is no case here", not this button.
  testWidgets('a lock with no case still offers the appeal route', (
    tester,
  ) async {
    await _pumpRouted(tester, user: _lockedUser(caseId: null));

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
