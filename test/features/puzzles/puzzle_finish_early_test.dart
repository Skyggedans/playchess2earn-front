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

const _id = 'tour01';

/// White rook on a1, the back rank mate on a8.
const _fen = '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1';

final _now = DateTime(2026, 8, 1, 10);

PuzzleSession _tournament({bool isFinished = false}) => PuzzleSession(
  id: _id,
  mode: .tournament,
  status: .running,
  stake: 5,
  pot: 15,
  seats: 3,
  serverNow: _now,
  deadlineAt: _now.add(const Duration(minutes: 3)),
  players: [
    const PuzzlePlayer(
      nickname: 'rival',
      score: 40,
      solved: 4,
      misses: 0,
      combo: 0,
      outcome: .pending,
      payout: 0,
      isYou: false,
    ),
    PuzzlePlayer(
      nickname: 'winged004',
      score: 30,
      solved: 3,
      misses: 0,
      combo: 0,
      outcome: .pending,
      payout: 0,
      isYou: true,
      isFinished: isFinished,
    ),
  ],
  current: PuzzleServe(
    ordinal: 3,
    fen: _fen,
    sideToMove: 'white',
    rating: 1200,
    moveCount: 1,
    ply: 0,
    servedAt: _now,
  ),
);

class _FakeRepository implements PuzzlesRepository {
  _FakeRepository({this.isFinished = false});

  bool isFinished;
  int finishCalls = 0;
  int leaveCalls = 0;
  int cashOutCalls = 0;
  int submitCalls = 0;

  @override
  Future<PuzzleSession> getSession(String sessionId) async =>
      _tournament(isFinished: isFinished);

  @override
  Future<PuzzleSession> finish(String sessionId) async {
    finishCalls++;
    isFinished = true;

    return _tournament(isFinished: true);
  }

  @override
  Future<PuzzleSession> leave(String sessionId) async {
    leaveCalls++;

    throw StateError('leaving a running tournament abandons the whole field');
  }

  @override
  Future<PuzzleSession> cashOut(String sessionId) async {
    cashOutCalls++;

    throw StateError('a tournament cannot be cashed out');
  }

  @override
  Future<PuzzleMoveResult> submitMove({
    required String sessionId,
    required int ordinal,
    required int ply,
    required String uci,
    int? clientElapsedMs,
    PuzzleMoveTelemetry? telemetry,
  }) async {
    submitCalls++;

    throw StateError('a finished player must not move');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SilentRealtime implements PuzzleSessionRealtimeDataSource {
  @override
  Stream<PuzzleSessionStompModel> watchSession() => const Stream.empty();
}

Future<void> _pump(WidgetTester tester, _FakeRepository repository) async {
  tester.view.physicalSize = const Size(1400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        puzzlesRepositoryProvider.overrideWithValue(repository),
        puzzleSessionRealtimeProvider(_id).overrideWithValue(_SilentRealtime()),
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

Offset _square(WidgetTester tester, dc.Square square) {
  final board = tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));
  final size = board.squareSize;
  final topLeft = tester.getTopLeft(find.byType(cg.Chessboard));

  return topLeft +
      Offset(
        square.file * size + size / 2,
        (7 - square.rank) * size + size / 2,
      );
}

void main() {
  testWidgets('finish early asks first, and keeping on solving changes '
      'nothing', (tester) async {
    final repository = _FakeRepository();

    await _pump(tester, repository);

    await tester.tap(find.text('Finish early'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Finish now?'), findsOneWidget);
    expect(find.textContaining('frozen at 30 points'), findsOneWidget);

    await tester.tap(find.text('Keep solving'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.finishCalls, 0);
    expect(find.text('Finish early'), findsOneWidget);
  });

  testWidgets('a confirmed finish freezes the run and waits for the field', (
    tester,
  ) async {
    final repository = _FakeRepository();

    await _pump(tester, repository);

    await tester.tap(find.text('Finish early'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Finish'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.finishCalls, 1);
    expect(find.text('Finished — waiting for the others'), findsOneWidget);
    expect(find.text('Finish early'), findsNothing);
    // The board stays up, frozen, rather than jumping to a result that has
    // not been settled yet.
    expect(find.byType(cg.Chessboard), findsOneWidget);
    expect(find.text('Play again'), findsNothing);
  });

  testWidgets('leaving a running tournament finishes only the viewer\'s run '
      'and waits for the field', (tester) async {
    final repository = _FakeRepository();

    await _pump(tester, repository);

    await tester.tap(find.text('Leave'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Finish now?'), findsOneWidget);

    await tester.tap(find.text('Finish'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.finishCalls, 1);
    expect(repository.leaveCalls, 0);
    expect(repository.cashOutCalls, 0);
    expect(find.text('Finished — waiting for the others'), findsOneWidget);
    expect(find.byType(cg.Chessboard), findsOneWidget);
    expect(find.text('Play again'), findsNothing);
  });

  testWidgets('keeping on solving from Leave in a tournament changes nothing', (
    tester,
  ) async {
    final repository = _FakeRepository();

    await _pump(tester, repository);

    await tester.tap(find.text('Leave'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Keep solving'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.finishCalls, 0);
    expect(repository.leaveCalls, 0);
    expect(find.text('Finish early'), findsOneWidget);
  });

  testWidgets('the board of a finished player takes no moves', (tester) async {
    final repository = _FakeRepository(isFinished: true);

    await _pump(tester, repository);

    expect(find.text('Finished — waiting for the others'), findsOneWidget);

    await tester.tapAt(_square(tester, dc.Square.a1));
    await tester.pump();
    await tester.tapAt(_square(tester, dc.Square.a8));
    await tester.pump(const Duration(milliseconds: 16));

    expect(repository.submitCalls, 0);
  });
}
