import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/blocks/live_seats_block.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/duel_rail.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/standings_rail.dart';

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
    await _pump(tester, LiveSeatsBlock(seats: const [], onJoin: (_) {}));

    expect(find.textContaining('Live now'), findsNothing);
  });

  testWidgets('real open tables are listed with their pot', (tester) async {
    await _pump(
      tester,
      LiveSeatsBlock(
        seats: [
          PuzzleOpenSeat(
            tableId: 'tbl-1',
            mode: .duel,
            stake: 10,
            pot: 20,
            seats: 2,
            seatsTaken: 1,
            openedAt: DateTime(2026, 8, 1, 10),
            player: const PuzzleOpenSeatPlayer(nickname: 'rival', rating: 1500),
          ),
        ],
        onJoin: (_) {},
      ),
    );

    expect(find.textContaining('Live now'), findsOneWidget);
    expect(find.textContaining('1/2 seated'), findsOneWidget);
    expect(find.textContaining('Join'), findsOneWidget);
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
