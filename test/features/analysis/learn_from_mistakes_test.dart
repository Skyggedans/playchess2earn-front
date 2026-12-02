import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/mistake_drills.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_moves.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

final _t = AppLocale.en.buildSync().analysis;
final _l10n = _t.learn;

const _afterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';
const _afterQh5 =
    'rnbqkbnr/pppp1ppp/8/4p2Q/4P3/8/PPPP1PPP/RNB1KBNR b KQkq - 1 2';

/// 1. e4 e5? 2. Qh5?! Ke7?? — two bad moves by black, the engine wanting
/// 1... c5 and 2... Nc6, and only an inaccuracy by white.
const _moves = [
  MoveAnalysis(ply: 1, side: .white, san: 'e4', uci: 'e2e4', fen: _afterE4),
  MoveAnalysis(
    ply: 2,
    side: .black,
    san: 'e5',
    uci: 'e7e5',
    bestMove: 'c7c5',
    cpLoss: 150,
    quality: .mistake,
    fen: 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2',
  ),
  MoveAnalysis(
    ply: 3,
    side: .white,
    san: 'Qh5',
    uci: 'd1h5',
    bestMove: 'g1f3',
    cpLoss: 60,
    quality: .inaccuracy,
    fen: _afterQh5,
  ),
  MoveAnalysis(
    ply: 4,
    side: .black,
    san: 'Ke7',
    uci: 'e8e7',
    bestMove: 'b8c6',
    cpLoss: 600,
    quality: .blunder,
    fen: 'rnbq1bnr/ppppkppp/8/4p2Q/4P3/8/PPPP1PPP/RNB1KBNR w KQ - 2 3',
  ),
];

const _analysis = GameAnalysis(status: .ready, moves: _moves);

class _FakeAnalysis implements AnalysisRepository {
  @override
  Future<AnalysisUnlock> getUnlock(String gameId, int round) async =>
      const AnalysisUnlock(
        isUnlocked: false,
        questionsLeft: 0,
        creditBalance: 0,
        questionsPerCredit: 10,
      );

  @override
  Future<AnalysisUnlock> unlock(String gameId, int round) async =>
      const AnalysisUnlock(
        isUnlocked: true,
        questionsLeft: 10,
        creditBalance: 0,
        questionsPerCredit: 10,
      );

  @override
  Future<GameAnalysis> getAnalysis(String gameId, int round) async => _analysis;

  @override
  Future<GameNarrative> getNarrative(
    String gameId,
    int round,
    String lang,
  ) async => const GameNarrative(status: .ready, text: 'A short game.');
}

Future<void> _pump(
  WidgetTester tester, {
  MoveSide? viewerSide,
  GameAnalysis analysis = _analysis,
}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        analysisRepositoryProvider('g1').overrideWithValue(_FakeAnalysis()),
        boardPreferencesProvider.overrideWith(
          (ref) => (premove: false, autoQueen: true),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AnalysisMoves(
                gameId: 'g1',
                round: 1,
                analysis: analysis,
                viewerSide: viewerSide,
                navigation: AnalysisNavigation(
                  currentPly: null,
                  onSeek: (_) {},
                  onFirst: () {},
                  onPrevious: () {},
                  onNext: () {},
                  onLast: () {},
                ),
                maxListHeight: null,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
}

Finder _button() => find.text(_l10n.button);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _open(WidgetTester tester) => _tap(tester, _button());

cg.Chessboard _board(WidgetTester tester) =>
    tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));

/// The pieces on the training board, as a FEN's first field.
String _placement(WidgetTester tester) =>
    _board(tester).controller.fen.split(' ').first;

String _placementOf(String fen) => fen.split(' ').first;

/// The centre of [square] on the board, whichever way it faces.
Offset _square(WidgetTester tester, String name) {
  final board = _board(tester);
  final square = dc.Square.fromName(name);
  final size = board.squareSize;
  final topLeft = tester.getTopLeft(find.byType(cg.Chessboard));
  final isBlackBelow = board.orientation == dc.Side.black;
  final column = isBlackBelow ? 7 - square.file : square.file;
  final row = isBlackBelow ? square.rank : 7 - square.rank;

  return topLeft + Offset(column * size + size / 2, row * size + size / 2);
}

Future<void> _play(WidgetTester tester, String uci) async {
  await tester.tapAt(_square(tester, uci.substring(0, 2)));
  await tester.pump();
  await tester.tapAt(_square(tester, uci.substring(2, 4)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// "Learn from mistakes" (EG-869): the player's own mistakes and blunders
/// replayed as exercises, from the analysis already stored for the round —
/// the position before each bad move, the player to find the engine's move.
void main() {
  group('the drills', () {
    test('are the player\'s mistakes and blunders, in the order played', () {
      final drills = mistakeDrillsOf(_moves, .black);

      expect(drills.map((d) => d.move.ply), [2, 4]);
      expect(drills.map((d) => d.fenBefore), [_afterE4, _afterQh5]);
      expect(mistakeDrillsOf(_moves, .white), isEmpty);
    });

    test('a bad first move starts from the initial position', () {
      const opening = MoveAnalysis(
        ply: 1,
        side: .white,
        san: 'f3',
        uci: 'f2f3',
        bestMove: 'e2e4',
        quality: .mistake,
      );

      expect(
        mistakeDrillsOf(const [opening], .white).single.fenBefore,
        dc.kInitialFEN,
      );
    });
  });

  group('the button', () {
    testWidgets('is not offered to a spectator', (tester) async {
      await _pump(tester);

      expect(_button(), findsNothing);
    });

    testWidgets('is not offered to a player whose worst is an inaccuracy', (
      tester,
    ) async {
      await _pump(tester, viewerSide: .white);

      expect(_button(), findsNothing);
    });

    testWidgets('is offered to a player with a blunder', (tester) async {
      await _pump(tester, viewerSide: .black);

      expect(_button(), findsOneWidget);
    });
  });

  group('the training', () {
    testWidgets('opens on the position before the first bad move, the '
        'player to move with the board their way up', (tester) async {
      await _pump(tester, viewerSide: .black);
      await _open(tester);

      expect(find.text(_l10n.prompt(number: 1, move: 'e5?')), findsOneWidget);
      expect(find.text(_l10n.task), findsOneWidget);
      expect(find.text(_l10n.progress(current: 1, total: 2)), findsOneWidget);
      expect(_placement(tester), _placementOf(_afterE4));
      expect(_board(tester).orientation, dc.Side.black);
    });

    testWidgets('the best move is found, and the next one comes up', (
      tester,
    ) async {
      await _pump(tester, viewerSide: .black);
      await _open(tester);
      await _play(tester, 'c7c5');

      expect(find.text(_l10n.found), findsOneWidget);

      await _tap(tester, find.text(_l10n.next));

      expect(find.text(_l10n.prompt(number: 2, move: 'Ke7??')), findsOneWidget);
      expect(find.text(_l10n.progress(current: 2, total: 2)), findsOneWidget);
      expect(_placement(tester), _placementOf(_afterQh5));
    });

    testWidgets('a wrong move is not quite, and can be retried', (
      tester,
    ) async {
      await _pump(tester, viewerSide: .black);
      await _open(tester);
      await _play(tester, 'g8f6');

      expect(find.text(_l10n.notQuite), findsOneWidget);
      expect(find.text(_l10n.found), findsNothing);

      await _tap(tester, find.text(_l10n.retry));

      expect(find.text(_l10n.notQuite), findsNothing);
      expect(find.text(_l10n.task), findsOneWidget);
      expect(_placement(tester), _placementOf(_afterE4));

      await _play(tester, 'c7c5');

      expect(find.text(_l10n.found), findsOneWidget);
    });

    testWidgets('show me names the best move and plays it on the board', (
      tester,
    ) async {
      await _pump(tester, viewerSide: .black);
      await _open(tester);
      await _play(tester, 'g8f6');
      await _tap(tester, find.text(_l10n.showMe));

      expect(find.text(_t.bestWas(move: 'c5')), findsOneWidget);
      expect(
        _placement(tester),
        'rnbqkbnr/pp1ppppp/8/2p5/4P3/8/PPPP1PPP/RNBQKBNR',
      );
    });

    testWidgets('skip moves on to the next bad move', (tester) async {
      await _pump(tester, viewerSide: .black);
      await _open(tester);
      await _play(tester, 'g8f6');
      await _tap(tester, find.text(_l10n.skip));

      expect(find.text(_l10n.progress(current: 2, total: 2)), findsOneWidget);
      expect(_placement(tester), _placementOf(_afterQh5));
    });

    testWidgets('the summary counts only the moves found', (tester) async {
      await _pump(tester, viewerSide: .black);
      await _open(tester);

      // The first shown, not found.
      await _play(tester, 'g8f6');
      await _tap(tester, find.text(_l10n.showMe));
      await _tap(tester, find.text(_l10n.next));

      // The second found on a retry.
      await _play(tester, 'g8f6');
      await _tap(tester, find.text(_l10n.retry));
      await _play(tester, 'b8c6');
      await _tap(tester, find.text(_l10n.next));

      expect(find.text(_l10n.summary(found: 1, total: 2)), findsOneWidget);

      await _tap(tester, find.text(_l10n.done));

      expect(find.byType(cg.Chessboard), findsNothing);
      expect(_button(), findsOneWidget);
    });

    testWidgets('can be left at any point', (tester) async {
      await _pump(tester, viewerSide: .black);
      await _open(tester);

      await _tap(tester, find.byTooltip(_l10n.close));

      expect(find.byType(cg.Chessboard), findsNothing);
    });
  });
}
