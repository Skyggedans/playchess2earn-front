import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_result_card.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/piece_role.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

PuzzleSession _session({
  required PuzzleMode mode,
  required double stake,
  required PuzzlePlayerOutcome outcome,
  required double payout,
  int solved = 7,
  int score = 12,
  int? place,
  int rivals = 0,
  PuzzlePayoutStatus payoutStatus = .legacy,
}) => PuzzleSession(
  id: 'abc123',
  mode: mode,
  status: .settled,
  stake: stake,
  pot: stake * 2,
  seats: 1,
  serverNow: DateTime(2026, 8),
  players: [
    PuzzlePlayer(
      nickname: 'winged004',
      score: score,
      solved: solved,
      misses: 0,
      combo: 0,
      outcome: outcome,
      payout: payout,
      isYou: true,
      place: place,
      payoutStatus: payoutStatus,
    ),
    for (final index in Iterable<int>.generate(rivals))
      PuzzlePlayer(
        nickname: 'rival$index',
        score: 0,
        solved: 0,
        misses: 0,
        combo: 0,
        outcome: .lost,
        payout: 0,
        isYou: false,
      ),
  ],
);

Future<void> _pump(WidgetTester tester, PuzzleSession session) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PuzzleResultCard(session: session, onPlayAgain: () {}),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a won staked session shows the net gain, not the gross pot', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .won, payout: 24),
    );

    expect(find.text('You won!'), findsOneWidget);
    expect(find.text('+'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
  });

  testWidgets('a lost staked session shows the stake going out', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .lost, payout: 0),
    );

    expect(find.text('No payout'), findsOneWidget);
    expect(find.text('−'), findsOneWidget);
    // The net figure, and the stake line under it that explains it.
    expect(find.text('10'), findsNWidgets(2));
    expect(find.text('lost'), findsOneWidget);
  });

  testWidgets('a free session shows no payout box at all', (tester) async {
    // There is no money to report, and a zero would read as a loss.
    await _pump(
      tester,
      _session(mode: .free, stake: 0, outcome: .won, payout: 0, solved: 1),
    );

    expect(find.text('Nice solve!'), findsOneWidget);
    expect(find.text('+'), findsNothing);
    expect(find.text('−'), findsNothing);
  });

  testWidgets('a ranked field reports where the player placed', (tester) async {
    await _pump(
      tester,
      _session(
        mode: .race,
        stake: 10,
        outcome: .placed,
        payout: 27,
        place: 2,
        rivals: 5,
      ),
    );

    expect(find.text('Placed'), findsOneWidget);
    // "2/6" — the place out of the field it was won in (`result.jsx:25`).
    expect(find.text('2/6', findRichText: true), findsOneWidget);
  });

  testWidgets('the solve counters come straight off the player row', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .cashedOut, payout: 24),
    );

    expect(find.text('7'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('the card names the arena in its own glyph and name', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .won, payout: 24),
    );

    expect(find.text('Rush Bet'), findsOneWidget);
    expect(find.byIcon(Icons.local_fire_department_outlined), findsOneWidget);
  });

  testWidgets('a win says what the net is made of: payout and stake', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .won, payout: 24),
    );

    expect(find.text('payout'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('stake'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('a free session has no stake line', (tester) async {
    await _pump(
      tester,
      _session(mode: .free, stake: 0, outcome: .won, payout: 0, solved: 1),
    );

    expect(find.text('stake'), findsNothing);
    expect(find.text('Free puzzle'), findsOneWidget);
  });

  testWidgets('the card has no in-app Back to lobby link, only Play again', (
    tester,
  ) async {
    // Back is the browser button and the AppBar arrow, never a link in the
    // page — even though the mockup's `result.jsx` draws one.
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .lost, payout: 0),
    );

    expect(find.text('Back to lobby'), findsNothing);
    expect(find.text('Play again'), findsOneWidget);
  });

  group('a refunded session', () {
    testWidgets(
      'tells the player the stake came back, never that it was lost',
      (tester) async {
        // The server records REFUNDED for a table that never started and for a
        // duel nobody solved: either way the whole stake goes back.
        await _pump(
          tester,
          _session(mode: .duel, stake: 10, outcome: .refunded, payout: 0),
        );

        expect(find.text('Stake refunded'), findsOneWidget);
        expect(find.text('No payout'), findsNothing);
        expect(find.text('lost'), findsNothing);
        expect(find.text('−'), findsNothing);
      },
    );

    testWidgets('names the amount that went back to the balance', (
      tester,
    ) async {
      await _pump(
        tester,
        _session(mode: .duel, stake: 10, outcome: .refunded, payout: 0),
      );

      expect(find.text('refund'), findsOneWidget);
      expect(find.text('stake'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('refunded to your balance'), findsOneWidget);
    });

    testWidgets('is drawn in gold, neither the win green nor the loss red', (
      tester,
    ) async {
      await _pump(
        tester,
        _session(mode: .duel, stake: 10, outcome: .refunded, payout: 10),
      );

      final refund = tester.widget<Text>(find.text('refund'));
      final icon = tester.widget<Icon>(find.byIcon(Icons.replay_rounded));

      expect(refund.style?.color, Palette.yellow);
      expect(icon.color, Palette.yellow);
    });
  });

  group('every outcome a staked session settles into has its own title', () {
    const titles = {
      PuzzlePlayerOutcome.pending: 'No payout',
      PuzzlePlayerOutcome.won: 'You won!',
      PuzzlePlayerOutcome.lost: 'No payout',
      PuzzlePlayerOutcome.cashedOut: 'You won!',
      PuzzlePlayerOutcome.placed: 'You won!',
      PuzzlePlayerOutcome.forfeited: 'No payout',
      PuzzlePlayerOutcome.refunded: 'Stake refunded',
      PuzzlePlayerOutcome.unknown: 'No payout',
    };

    test('the table covers the whole enum', () {
      expect(titles.keys, unorderedEquals(PuzzlePlayerOutcome.values));
    });

    for (final MapEntry(key: outcome, value: title) in titles.entries) {
      testWidgets('${outcome.name} reads "$title"', (tester) async {
        await _pump(
          tester,
          _session(mode: .rush, stake: 10, outcome: outcome, payout: 24),
        );

        expect(find.text(title), findsOneWidget);
      });
    }
  });

  testWidgets('a win is crowned with a green queen, not an icon', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .duel, stake: 10, outcome: .won, payout: 18),
    );

    final mark = tester.widget<PieceMark>(find.byType(PieceMark).first);

    expect(mark.role, PieceRole.queen);
    expect(mark.color, Palette.green);
    expect(tester.getSize(find.byType(PieceMark).first).width, greaterThan(40));
    expect(find.byIcon(Icons.emoji_events_outlined), findsNothing);
  });

  testWidgets('a loss shows a red bishop, not an icon', (tester) async {
    await _pump(
      tester,
      _session(mode: .duel, stake: 10, outcome: .lost, payout: 0),
    );

    final mark = tester.widget<PieceMark>(find.byType(PieceMark).first);

    expect(mark.role, PieceRole.bishop);
    expect(mark.color, Palette.red);
    expect(find.byIcon(Icons.shield_moon_outlined), findsNothing);
  });

  testWidgets('the card is never wider than the mockup’s 460', (tester) async {
    await _pump(
      tester,
      _session(mode: .duel, stake: 10, outcome: .won, payout: 18),
    );

    expect(tester.getSize(find.byKey(PuzzleResultCard.cardKey)).width, 460);
  });

  testWidgets('a win draws the card’s border in green, a loss does not', (
    tester,
  ) async {
    Color? border() {
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(PuzzleResultCard.cardKey),
              matching: find.byType(Container),
            )
            .first,
      );

      return ((box.decoration! as BoxDecoration).border! as Border).top.color;
    }

    await _pump(
      tester,
      _session(mode: .duel, stake: 10, outcome: .won, payout: 18),
    );

    expect(border(), PuzzleResultCard.winBorder);

    await _pump(
      tester,
      _session(mode: .duel, stake: 10, outcome: .lost, payout: 0),
    );

    expect(border(), isNot(PuzzleResultCard.winBorder));
  });

  group('a payout and its fair-play review (EG-824)', () {
    Color? colorOf(WidgetTester tester, String text) =>
        tester.widget<Text>(find.text(text)).style?.color;

    testWidgets('a win under review names the review in gold, not a figure', (
      tester,
    ) async {
      await _pump(
        tester,
        _session(
          mode: .duel,
          stake: 10,
          outcome: .won,
          payout: 18.8,
          payoutStatus: .underReview,
        ),
      );

      expect(find.text('Under fair-play review'), findsOneWidget);
      expect(colorOf(tester, 'Under fair-play review'), Palette.yellow);
      expect(
        find.text('Credited after the review, usually within a few hours'),
        findsOneWidget,
      );
      // Nothing has landed yet, so no signed figure says it has.
      expect(find.text('+'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a credited win reads as a win always has', (tester) async {
      await _pump(
        tester,
        _session(
          mode: .rush,
          stake: 10,
          outcome: .won,
          payout: 24,
          payoutStatus: .credited,
        ),
      );

      expect(find.text('You won!'), findsOneWidget);
      expect(find.text('+'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
      expect(find.text('Under fair-play review'), findsNothing);
    });

    testWidgets('a refused payout says so and leads to the Tribunal', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final session = _session(
        mode: .duel,
        stake: 10,
        outcome: .won,
        payout: 18.8,
        payoutStatus: .refused,
      );

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: SingleChildScrollView(
                child: PuzzleResultCard(session: session, onPlayAgain: () {}),
              ),
            ),
          ),
          GoRoute(
            path: '/@me/:tab',
            builder: (_, state) =>
                Text('profile-${state.pathParameters['tab']}'),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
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

      expect(
        find.text('Payout refused after fair-play review'),
        findsOneWidget,
      );
      expect(find.text('+'), findsNothing);
      expect(find.text('You won!'), findsNothing);

      await tester.tap(find.textContaining('Tribunal'));
      await tester.pumpAndSettle();

      expect(find.text('profile-tribunal'), findsOneWidget);
    });

    testWidgets('a session from a server that names no review reads as '
        'today', (tester) async {
      await _pump(
        tester,
        _session(mode: .rush, stake: 10, outcome: .won, payout: 24),
      );

      expect(find.text('+'), findsOneWidget);
      expect(find.text('Under fair-play review'), findsNothing);
      expect(find.text('Payout refused after fair-play review'), findsNothing);
    });
  });
}
