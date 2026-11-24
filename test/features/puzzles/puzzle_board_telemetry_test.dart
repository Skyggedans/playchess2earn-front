import 'dart:async';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_focus_signals.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_session_realtime_datasource.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzle_session_page.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _id = 'sess01';

/// White rook on a1, the back rank mate on a8.
const _fen = '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1';

final _now = DateTime(2026, 8, 1, 10);

PuzzleSession _session() => PuzzleSession(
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
    fen: _fen,
    sideToMove: 'white',
    rating: 1400,
    moveCount: 1,
    ply: 0,
    servedAt: _now,
  ),
);

class _FakeRepository implements PuzzlesRepository {
  final sent = <PuzzleMoveTelemetry?>[];

  @override
  Future<PuzzleSession> getSession(String sessionId) async => _session();

  @override
  Future<PuzzleMoveResult> submitMove({
    required String sessionId,
    required int ordinal,
    required int ply,
    required String uci,
    int? clientElapsedMs,
    PuzzleMoveTelemetry? telemetry,
  }) async {
    sent.add(telemetry);

    return const PuzzleMoveResult(
      isCorrect: false,
      isSolved: false,
      result: .pending,
      points: 0,
      score: 0,
      solvedCount: 0,
      misses: 1,
      combo: 0,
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

class _QuietFocus implements PuzzleFocusSignals {
  final _controller = StreamController<PuzzleFocusEvent>.broadcast();

  @override
  Stream<PuzzleFocusEvent> get events => _controller.stream;

  @override
  bool get isWebdriver => false;

  @override
  void dispose() {}
}

Future<_FakeRepository> _pump(WidgetTester tester) async {
  final repository = _FakeRepository();

  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        puzzlesRepositoryProvider.overrideWithValue(repository),
        puzzleSessionRealtimeProvider(_id).overrideWithValue(_QuietRealtime()),
        puzzleFocusSignalsProvider.overrideWithValue(_QuietFocus()),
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

  return repository;
}

/// The centre of [square] on the board, white at the bottom.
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
  testWidgets('a move made by two taps says so, with the taps counted', (
    tester,
  ) async {
    final repository = await _pump(tester);

    await tester.tapAt(_square(tester, dc.Square.a1));
    await tester.pump();
    await tester.tapAt(_square(tester, dc.Square.a8));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final telemetry = repository.sent.single!;

    expect(telemetry.inputKind, PuzzleInputKind.tap);
    // The first tap's press and release at least: the board plays a tapped
    // move on the second press, before this listener has counted it.
    expect(telemetry.pointerEvents, greaterThanOrEqualTo(2));
    // A touch never hovers.
    expect(telemetry.hasHoveredBeforeMove, isFalse);

    await tester.pumpAndSettle();
  });

  testWidgets('a move dragged across the board is reported as a drag', (
    tester,
  ) async {
    final repository = await _pump(tester);

    final from = _square(tester, dc.Square.a1);
    final to = _square(tester, dc.Square.a8);
    final gesture = await tester.startGesture(from);

    await tester.pump();

    for (final step in Iterable<int>.generate(10, (k) => k + 1)) {
      await gesture.moveTo(Offset.lerp(from, to, step / 10)!);
      await tester.pump();
    }

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final telemetry = repository.sent.single!;

    expect(telemetry.inputKind, PuzzleInputKind.drag);
    expect(telemetry.pointerEvents, greaterThan(10));

    await tester.pumpAndSettle();
  });

  testWidgets('a mouse that hovered the board before the move is noted', (
    tester,
  ) async {
    final repository = await _pump(tester);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);

    await mouse.addPointer(location: _square(tester, dc.Square.d4));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(_square(tester, dc.Square.a2));
    await tester.pump();

    await mouse.moveTo(_square(tester, dc.Square.a1));
    await mouse.down(_square(tester, dc.Square.a1));
    await mouse.up();
    await tester.pump();
    await mouse.moveTo(_square(tester, dc.Square.a8));
    await mouse.down(_square(tester, dc.Square.a8));
    await mouse.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(repository.sent.single!.hasHoveredBeforeMove, isTrue);

    await tester.pumpAndSettle();
  });
}
