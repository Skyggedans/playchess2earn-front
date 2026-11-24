import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzle_session_page.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_solve_foot.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _id = 'sess01';

/// White rook on a1, the back rank mate on a8.
const _fen = '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1';

final _now = DateTime(2026, 8, 1, 10);

PuzzleSession _session() => PuzzleSession(
  id: _id,
  mode: .free,
  status: .running,
  stake: 0,
  pot: 0,
  seats: 1,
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
    rating: 1200,
    moveCount: 1,
    ply: 0,
    servedAt: _now,
  ),
);

PuzzleMoveResult _result({
  required bool isCorrect,
  bool isSolved = false,
  int points = 0,
}) => PuzzleMoveResult(
  isCorrect: isCorrect,
  isSolved: isSolved,
  result: isSolved ? .solved : .pending,
  points: points,
  score: points,
  solvedCount: isSolved ? 1 : 0,
  misses: isCorrect ? 0 : 1,
  combo: 0,
  fen: _fen,
);

class _FakeRepository implements PuzzlesRepository {
  _FakeRepository({this.onSubmit, this.onHint});

  final Future<PuzzleMoveResult> Function()? onSubmit;
  final Future<PuzzleHint> Function()? onHint;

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
  }) => onSubmit!();

  @override
  Future<PuzzleHint> requestHint({
    required String sessionId,
    required int ordinal,
  }) => onHint!();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(
  WidgetTester tester,
  _FakeRepository repository, {
  Size window = const Size(800, 1400),
}) async {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        puzzlesRepositoryProvider.overrideWithValue(repository),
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

Future<void> _playRookToA8(WidgetTester tester) async {
  await tester.tapAt(_square(tester, dc.Square.a1));
  await tester.pump();
  await tester.tapAt(_square(tester, dc.Square.a8));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
}

/// How far the shake has pushed the board sideways right now.
double _shakeOffset(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(ShakeableDialog),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getTranslation()
    .x;

void main() {
  testWidgets('a wrong move shakes the board', (tester) async {
    await _pump(
      tester,
      _FakeRepository(onSubmit: () async => _result(isCorrect: false)),
    );

    expect(_shakeOffset(tester), 0);

    await _playRookToA8(tester);
    await tester.pump(const Duration(milliseconds: 50));

    expect(_shakeOffset(tester).abs(), greaterThan(1));

    await tester.pumpAndSettle();
  });

  testWidgets('a right move does not shake, and flashes its points', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepository(
        onSubmit: () async =>
            _result(isCorrect: true, isSolved: true, points: 3),
      ),
    );

    await _playRookToA8(tester);
    await tester.pump(const Duration(milliseconds: 50));

    expect(_shakeOffset(tester), 0);
    expect(find.text('+3'), findsOneWidget);
    expect(find.text('Solved!'), findsOneWidget);

    await tester.pumpAndSettle();
  });

  testWidgets('a move the server never answered keeps the board and says so', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepository(onSubmit: () async => throw Exception('offline')),
    );

    await _playRookToA8(tester);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(cg.Chessboard), findsOneWidget);
    expect(find.text('That session is no longer available.'), findsNothing);
    expect(find.text('Could not send that move. Try again.'), findsOneWidget);
  });

  testWidgets('a hint that failed keeps the board and says so', (tester) async {
    await _pump(
      tester,
      _FakeRepository(onHint: () async => throw Exception('offline')),
    );

    await tester.tap(find.text('Hint'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(cg.Chessboard), findsOneWidget);
    expect(find.text('Could not get a hint. Try again.'), findsOneWidget);
  });

  testWidgets('a hint lights the from-square on the board', (tester) async {
    await _pump(
      tester,
      _FakeRepository(
        onHint: () async =>
            const PuzzleHint(fromSquare: 'a1', pointsFactorBps: 5000),
      ),
    );

    await tester.tap(find.text('Hint'));
    await tester.pump(const Duration(milliseconds: 100));

    final marker = find.byKey(const ValueKey('puzzle-hint-square'));

    expect(marker, findsOneWidget);

    final board = tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));
    final size = board.squareSize;
    final a1 = _square(tester, dc.Square.a1);

    expect(tester.getCenter(marker).dx, moreOrLessEquals(a1.dx, epsilon: 1));
    expect(tester.getCenter(marker).dy, moreOrLessEquals(a1.dy, epsilon: 1));
    expect(tester.getSize(marker).width, moreOrLessEquals(size, epsilon: 1));
  });

  group('the board fits the window', () {
    testWidgets('on a laptop screen the board and the hint bar under it are '
        'all in view, without scrolling', (tester) async {
      await _pump(tester, _FakeRepository(), window: const Size(1280, 720));

      final board = tester.getRect(find.byType(cg.Chessboard));
      final foot = tester.getRect(find.byType(PuzzleSolveFoot));

      expect(board.width, closeTo(board.height, 0.5));
      expect(foot.bottom, lessThanOrEqualTo(720));
      // Shrunk to fit, not to a stamp.
      expect(board.height, greaterThan(450));
    });

    testWidgets('on a phone the board still takes the full width', (
      tester,
    ) async {
      await _pump(tester, _FakeRepository(), window: const Size(390, 844));

      final board = tester.getRect(find.byType(cg.Chessboard));
      final foot = tester.getRect(find.byType(PuzzleSolveFoot));

      expect(board.width, greaterThan(330));
      expect(board.width, closeTo(board.height, 0.5));
      expect(foot.top, greaterThan(board.bottom));
    });

    testWidgets('on a window too short for a playable board, the board keeps '
        'a playable size and the page scrolls', (tester) async {
      await _pump(tester, _FakeRepository(), window: const Size(1280, 360));

      expect(
        tester.getSize(find.byType(cg.Chessboard)).height,
        greaterThanOrEqualTo(280),
      );
    });
  });
}
