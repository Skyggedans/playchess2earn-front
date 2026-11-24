import 'dart:async';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_session_realtime_datasource.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzle_session_page.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _id = 'sess01';

/// The back-rank mate colour-flipped, as a paid puzzle is now served (EG-817):
/// black's rook on a8 mates the white king on g1 with a8-a1.
const _flippedFen = 'r5k1/8/8/8/8/8/5PPP/6K1 b - - 0 1';

final _now = DateTime(2026, 8, 1, 10);

final _t = AppLocale.en.buildSync().puzzles.solve;

PuzzleSession _session({required String sideToMove}) => PuzzleSession(
  id: _id,
  mode: .duel,
  status: .running,
  stake: 5,
  pot: 10,
  seats: 2,
  serverNow: _now,
  players: const [
    PuzzlePlayer(
      nickname: 'winged004',
      score: 0,
      solved: 0,
      misses: 0,
      combo: 0,
      outcome: .pending,
      payout: 0,
      isYou: true,
    ),
  ],
  current: PuzzleServe(
    ordinal: 0,
    fen: _flippedFen,
    sideToMove: sideToMove,
    rating: 1400,
    moveCount: 1,
    ply: 0,
    servedAt: _now,
  ),
);

class _FakeRepository implements PuzzlesRepository {
  _FakeRepository(this.session);

  final PuzzleSession session;

  final submitted = <String>[];

  @override
  Future<PuzzleSession> getSession(String sessionId) async => session;

  @override
  Future<PuzzleMoveResult> submitMove({
    required String sessionId,
    required int ordinal,
    required int ply,
    required String uci,
    int? clientElapsedMs,
    PuzzleMoveTelemetry? telemetry,
  }) async {
    submitted.add(uci);

    return const PuzzleMoveResult(
      isCorrect: true,
      isSolved: true,
      result: .solved,
      points: 3,
      score: 3,
      solvedCount: 1,
      misses: 0,
      combo: 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _QuietRealtime implements PuzzleSessionRealtimeDataSource {
  final _controller = StreamController<PuzzleSessionStompModel>.broadcast();

  @override
  Stream<PuzzleSessionStompModel> watchSession() => _controller.stream;
}

Future<void> _pump(WidgetTester tester, _FakeRepository repository) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        puzzlesRepositoryProvider.overrideWithValue(repository),
        puzzleSessionRealtimeProvider(_id).overrideWithValue(_QuietRealtime()),
        currentUserProvider.overrideWith((ref) async => null),
        boardPreferencesProvider.overrideWith(
          (ref) => (premove: false, autoQueen: true),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: PuzzleSessionPage(sessionId: _id)),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
}

/// The centre of [square] on a board drawn with black at the bottom.
Offset _blackSquare(WidgetTester tester, dc.Square square) {
  final board = tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));
  final size = board.squareSize;
  final topLeft = tester.getTopLeft(find.byType(cg.Chessboard));

  return topLeft +
      Offset(
        (7 - square.file) * size + size / 2,
        square.rank * size + size / 2,
      );
}

void main() {
  // A paid puzzle is served mirrored and/or colour-flipped per attempt, so
  // the solver is as often Black as White. Everything the screen says about
  // sides has to come off the served position, never an assumption.
  testWidgets('a black-to-move puzzle is drawn from black’s side', (
    tester,
  ) async {
    await _pump(tester, _FakeRepository(_session(sideToMove: 'black')));

    final board = tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));

    expect(board.orientation, dc.Side.black);
    expect(find.textContaining(_t.blackToMove, findRichText: true), findsOne);
    expect(
      find.textContaining(_t.whiteToMove, findRichText: true),
      findsNothing,
    );
  });

  testWidgets('the hint names the side the served position puts to move', (
    tester,
  ) async {
    // The fen is what the board is drawn from and what the server validates
    // against; a `sideToMove` that disagrees with it must not make the bar
    // say "White to move" over a board that only lets Black play.
    await _pump(tester, _FakeRepository(_session(sideToMove: 'white')));

    expect(find.textContaining(_t.blackToMove, findRichText: true), findsOne);
    expect(
      find.textContaining(_t.whiteToMove, findRichText: true),
      findsNothing,
    );
  });

  testWidgets('black’s move is accepted and sent as black played it', (
    tester,
  ) async {
    final repository = _FakeRepository(_session(sideToMove: 'black'));

    await _pump(tester, repository);

    await tester.tapAt(_blackSquare(tester, dc.Square.a8));
    await tester.pump();
    await tester.tapAt(_blackSquare(tester, dc.Square.a1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(repository.submitted, ['a8a1']);

    await tester.pumpAndSettle();
  });
}
