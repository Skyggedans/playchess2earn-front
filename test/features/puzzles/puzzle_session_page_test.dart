import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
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
  }) => onSubmit!();

  @override
  Future<PuzzleHint> requestHint({
    required String sessionId,
    required int ordinal,
  }) => onHint!();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(WidgetTester tester, _FakeRepository repository) async {
  tester.view.physicalSize = const Size(800, 1400);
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

void main() {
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
}
