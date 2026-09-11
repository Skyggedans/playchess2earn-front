import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';

void main() {
  test('a serve maps its epoch stamp into a DateTime', () {
    const model = PuzzleServeModel(
      ordinal: 0,
      fen: '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1',
      sideToMove: 'white',
      rating: 1240,
      moveCount: 1,
      ply: 0,
      servedAt: 1735689600000,
      theme: 'backRank',
    );

    final entity = puzzleServeModelToEntity(model);

    expect(entity.servedAt, DateTime.fromMillisecondsSinceEpoch(1735689600000));
    expect(entity.theme, 'backRank');
  });

  test('a serve with no theme is a staked puzzle still being solved', () {
    // The server withholds the theme while a staked puzzle is unsolved —
    // "back rank" names the move.
    const model = PuzzleServeModel(
      ordinal: 0,
      fen: '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1',
      sideToMove: 'white',
      rating: 1240,
      moveCount: 1,
      ply: 0,
      servedAt: 1735689600000,
    );

    expect(puzzleServeModelToEntity(model).theme, isNull);
  });

  test('a mode this build does not know decodes without throwing', () {
    // The server can offer a mode a shipped client predates; hiding a card is
    // survivable, throwing on the whole hub is not.
    final model = PuzzleModeInfoModel.fromJson(const {
      'key': 'BLITZ_LADDER',
      'seats': 4,
      'stakes': <double>[5],
      'rakeBps': 800,
      'available': true,
    });

    expect(model.key, PuzzleModelMode.UNKNOWN);
    expect(puzzleModesToEntities([model]).single.key, PuzzleMode.unknown);
  });

  test('a mode the server has not flagged is not popular', () {
    // The flag is newer than the DTO; a server that predates it sends no key,
    // and the card must not light a badge on a field that was never there.
    final model = PuzzleModeInfoModel.fromJson(const {
      'key': 'DUEL',
      'seats': 2,
      'stakes': <double>[5, 10],
      'rakeBps': 1000,
      'available': true,
    });

    expect(puzzleModesToEntities([model]).single.isPopular, isFalse);
  });

  test('a mode the server flags popular carries the flag across', () {
    final model = PuzzleModeInfoModel.fromJson(const {
      'key': 'DUEL',
      'seats': 2,
      'stakes': <double>[5, 10],
      'rakeBps': 1000,
      'available': true,
      'popular': true,
    });

    expect(puzzleModesToEntities([model]).single.isPopular, isTrue);
  });

  test('a session maps its clock into absolute times', () {
    final model = PuzzleSessionModel.fromJson(const {
      'id': 'abc123',
      'mode': 'RUSH',
      'status': 'RUNNING',
      'stake': 10.0,
      'pot': 24.0,
      'seats': 1,
      'serverNow': 1735689600000,
      'deadlineAt': 1735689780000,
      'players': <Map<String, dynamic>>[],
    });

    final entity = puzzleSessionModelToEntity(model);

    expect(entity.mode, PuzzleMode.rush);
    expect(entity.status, PuzzleSessionStatus.running);
    // The clock is measured against the server's own now, not the device's — a
    // wrong device clock must not change the game.
    expect(entity.remaining, const Duration(minutes: 3));
  });

  test('a session with no deadline has no clock at all', () {
    final model = PuzzleSessionModel.fromJson(const {
      'id': 'abc123',
      'mode': 'FREE',
      'status': 'RUNNING',
      'stake': 0.0,
      'pot': 0.0,
      'seats': 1,
      'serverNow': 1735689600000,
      'players': <Map<String, dynamic>>[],
    });

    expect(puzzleSessionModelToEntity(model).remaining, isNull);
  });

  test('an expired deadline clamps to zero rather than going negative', () {
    final model = PuzzleSessionModel.fromJson(const {
      'id': 'abc123',
      'mode': 'RUSH',
      'status': 'RUNNING',
      'stake': 10.0,
      'pot': 24.0,
      'seats': 1,
      'serverNow': 1735689780000,
      'deadlineAt': 1735689600000,
      'players': <Map<String, dynamic>>[],
    });

    expect(puzzleSessionModelToEntity(model).remaining, Duration.zero);
  });

  test('a move result renames the wire booleans to read as verdicts', () {
    final model = PuzzleMoveResultModel.fromJson(const {
      'correct': true,
      'solved': false,
      'result': 'PENDING',
      'points': 0,
      'score': 3,
      'solvedCount': 1,
      'misses': 0,
      'combo': 2,
      'replyUci': 'f8d8',
      'fen': '3r2k1/5ppp/8/8/8/8/8/4R1K1 w - - 0 2',
    });

    final entity = puzzleMoveResultModelToEntity(model);

    expect(entity.isCorrect, isTrue);
    expect(entity.isSolved, isFalse);
    expect(entity.replyUci, 'f8d8');
  });

  test('amounts drop empty cents and group thousands', () {
    expect(puzzleAmount(184), '184');
    expect(puzzleAmount(12640), '12,640');
    expect(puzzleAmount(19.5), '19.50');
    expect(puzzleSignedAmount(-10), '−10');
    expect(puzzleSignedAmount(9), '+9');
  });
}
