import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/blocks/live_seats_block.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/duel_rail.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/standings_rail.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

PuzzlePlayer _player(
  String nickname, {
  int score = 0,
  int solved = 0,
  int misses = 0,
  bool isYou = false,
}) => PuzzlePlayer(
  nickname: nickname,
  score: score,
  solved: solved,
  misses: misses,
  combo: 0,
  outcome: .pending,
  payout: 0,
  isYou: isYou,
);

PuzzleSession _session({
  required PuzzleMode mode,
  required List<PuzzlePlayer> players,
  int seats = 2,
  DateTime? startsAt,
}) {
  final now = DateTime(2026, 8, 1, 10);

  return PuzzleSession(
    id: 'abc123',
    mode: mode,
    status: .running,
    stake: 10,
    pot: seats * 10,
    seats: seats,
    serverNow: now,
    startsAt: startsAt,
    deadlineAt: now.add(const Duration(seconds: 90)),
    players: players,
  );
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(700, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

/// The server clock the live fixtures are frozen at; every table below opened
/// 45.5 s before it, so a wait read off it lands on "45s" whichever
/// half-second the frame falls on.
final _serverNow = DateTime(2026, 8, 1, 10);

PuzzleOpenSeat _seat({
  required String tableId,
  required PuzzleMode mode,
  required double stake,
  int seats = 2,
  int seatsTaken = 1,
  String? title,
  int rating = 1500,
  String nickname = 'rival',
}) => PuzzleOpenSeat(
  tableId: tableId,
  mode: mode,
  stake: stake,
  pot: stake * seats,
  seats: seats,
  seatsTaken: seatsTaken,
  openedAt: _serverNow.subtract(const Duration(milliseconds: 45500)),
  player: PuzzleOpenSeatPlayer(
    nickname: nickname,
    rating: rating,
    title: title,
  ),
);

/// One table per Join tier: a $5 duel, a $10 race half full, a $25 duel.
LiveSeatsBlock _liveSeats({ValueChanged<PuzzleOpenSeat>? onJoin}) =>
    LiveSeatsBlock(
      serverNow: _serverNow,
      onJoin: onJoin ?? (_) {},
      seats: [
        _seat(tableId: 'tbl-1', mode: .duel, stake: 5),
        _seat(
          tableId: 'tbl-2',
          mode: .race,
          stake: 10,
          seats: 6,
          seatsTaken: 3,
          nickname: 'lazymeercat616',
          title: 'IM',
          rating: 1512,
        ),
        _seat(tableId: 'tbl-3', mode: .duel, stake: 25),
      ],
    );

/// The gradient painted under a card's Join — the kit keeps the button's
/// fields private, so the fill is read off the box it decorates.
Gradient? _joinFill(WidgetTester tester, String tableId) => tester
    .widgetList<Container>(
      find.descendant(
        of: find.descendant(
          of: find.byKey(ValueKey(tableId)),
          matching: find.byType(GradientButton),
        ),
        matching: find.byType(Container),
      ),
    )
    .map((c) => c.decoration)
    .whereType<BoxDecoration>()
    .single
    .gradient;

void main() {
  testWidgets('the duel rail shows both sides and what is at stake', (
    tester,
  ) async {
    await _pump(
      tester,
      DuelRail(
        session: _session(
          mode: .duel,
          players: [_player('winged004', isYou: true), _player('kingslayer_x')],
        ),
      ),
    );

    expect(find.text('You'), findsOneWidget);
    expect(find.text('kingslayer_x'), findsOneWidget);
    expect(find.text('VS'), findsOneWidget);
    expect(find.text('20'), findsWidgets);
  });

  testWidgets('a duel opponent who has solved it is shown as such', (
    tester,
  ) async {
    // Their state comes off the shared scoreboard, which carries no position —
    // you can see that they solved it, never what they played.
    await _pump(
      tester,
      DuelRail(
        session: _session(
          mode: .duel,
          players: [
            _player('winged004', isYou: true),
            _player('kingslayer_x', score: 3, solved: 1),
          ],
        ),
      ),
    );

    expect(find.text('Solved'), findsOneWidget);
  });

  testWidgets('standings rank by score, and the viewer is marked', (
    tester,
  ) async {
    await _pump(
      tester,
      StandingsRail(
        session: _session(
          mode: .race,
          seats: 6,
          players: [
            _player('slow', score: 1),
            _player('winged004', score: 9, isYou: true),
            _player('mid', score: 4),
          ],
        ),
      ),
    );

    expect(find.text('You'), findsOneWidget);
    expect(find.textContaining('9 pts'), findsOneWidget);
    expect(find.textContaining('#1 of 3'), findsOneWidget);
  });

  testWidgets('a race states how the podium splits the pot', (tester) async {
    await _pump(
      tester,
      StandingsRail(
        session: _session(
          mode: .race,
          seats: 6,
          players: [_player('winged004', isYou: true)],
        ),
      ),
    );

    expect(find.textContaining('50% / 30% / 20%'), findsOneWidget);
  });

  testWidgets('an empty queue renders nothing rather than inventing tables', (
    tester,
  ) async {
    // The mockup fabricates a feed with pickBots(6); a page that takes deposits
    // must not invent activity.
    await _pump(
      tester,
      LiveSeatsBlock(seats: const [], serverNow: _serverNow, onJoin: (_) {}),
    );

    expect(find.textContaining('Live now'), findsNothing);
  });

  testWidgets('an open table is a person, a wait and a stake', (tester) async {
    await _pump(tester, _liveSeats());

    expect(find.textContaining('Live now'), findsOneWidget);
    expect(find.text('3 open seats'), findsOneWidget);

    final duel = find.byKey(const ValueKey('tbl-1'));

    expect(
      find.descendant(of: duel, matching: find.text('PUZZLE DUEL')),
      findsOne,
    );
    expect(find.descendant(of: duel, matching: find.text('rival')), findsOne);
    expect(
      find.descendant(of: duel, matching: find.byType(UserAvatar)),
      findsOne,
    );
    // No verified title, so the line says what the number is.
    expect(
      find.descendant(of: duel, matching: find.text('rated · 1500')),
      findsOne,
    );
    expect(find.descendant(of: duel, matching: find.text('stake')), findsOne);
    expect(
      find.descendant(of: duel, matching: find.text('Join · 5')),
      findsOne,
    );
    // The pot was a derived number nobody asked for; the design has none.
    expect(find.textContaining('Pot'), findsNothing);
  });

  testWidgets('the wait is measured from the server clock, not the device', (
    tester,
  ) async {
    // Every table opened 45.5 s before the server's own now, so the label is
    // "45s" whatever this machine's clock says — the skew is cancelled out.
    await _pump(tester, _liveSeats());

    expect(find.text('⏳ 45s'), findsNWidgets(3));
  });

  testWidgets('a verified title stands in for the word rated', (tester) async {
    await _pump(tester, _liveSeats());

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('tbl-2')),
        matching: find.text('IM · 1512'),
      ),
      findsOne,
    );
  });

  testWidgets('only a table with more than two seats says how full it is', (
    tester,
  ) async {
    // A duel is one player waiting for one more; "1/2 seated" repeats the
    // card. A race is a field filling up, which is worth a line.
    await _pump(tester, _liveSeats());

    final seated = find.textContaining('seated');

    expect(seated, findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('tbl-2')),
        matching: find.text('3/6 seated'),
      ),
      findsOne,
    );
  });

  testWidgets('the Join button grades the stake: green, gold, bet', (
    tester,
  ) async {
    await _pump(tester, _liveSeats());

    expect(_joinFill(tester, 'tbl-1'), joinGreenGradient);
    expect(_joinFill(tester, 'tbl-2'), primaryGradient);
    expect(_joinFill(tester, 'tbl-3'), betGradient);
  });

  testWidgets('Join reaches the design\'s 44 floor', (tester) async {
    await _pump(tester, _liveSeats());

    final join = find.descendant(
      of: find.byKey(const ValueKey('tbl-1')),
      matching: find.byType(GradientButton),
    );

    expect(tester.getSize(join).height, greaterThanOrEqualTo(44));
  });

  testWidgets('tapping Join hands back the seat that was tapped', (
    tester,
  ) async {
    PuzzleOpenSeat? joined;

    await _pump(tester, _liveSeats(onJoin: (seat) => joined = seat));

    await tester.tap(find.text('Join · 25'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(joined?.tableId, 'tbl-3');
  });

  test('a broadcast updates the shared parts and keeps the viewer’s own', () {
    // The broadcast has no position and no per-viewer payout in it, so folding
    // it in must not blank what only the REST response knows.
    final current =
        _session(
          mode: .duel,
          players: [_player('winged004', isYou: true), _player('rival')],
        ).copyWith(
          current: PuzzleServe(
            ordinal: 0,
            fen: '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1',
            sideToMove: 'white',
            rating: 1200,
            moveCount: 1,
            ply: 0,
            servedAt: DateTime(2026, 8, 1, 10),
          ),
        );

    final update = PuzzleSessionStompModel.fromJson(const {
      'id': 'abc123',
      'mode': 'DUEL',
      'status': 'RUNNING',
      'seats': 2,
      'seatsTaken': 2,
      'serverNow': 1767261600000,
      'players': [
        {
          'nickname': 'winged004',
          'score': 3,
          'solved': 1,
          'misses': 0,
          'isDone': false,
        },
        {
          'nickname': 'rival',
          'score': 0,
          'solved': 0,
          'misses': 1,
          'isDone': true,
        },
      ],
    });

    final folded = puzzleStompModelToSession(update, current);

    expect(folded.you?.score, 3);
    expect(folded.players.firstWhere((p) => !p.isYou).misses, 1);
    // The puzzle being solved survives the fold.
    expect(folded.current?.fen, current.current?.fen);
  });
}
