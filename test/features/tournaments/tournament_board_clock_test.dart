import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// The server sends both clocks as they stood at the last move, plus whose move
/// it is, and deliberately does not decrement them — by the time the response
/// is read the number would already be wrong. The subtraction happens here, so
/// this is where it has to be right.
void main() {
  final lastMove = DateTime.utc(2026, 8, 28, 12);

  const white = TournamentBoardPlayer(
    userId: 1,
    nickname: 'white',
    rating: 1800,
    points: 4,
  );

  const black = TournamentBoardPlayer(
    userId: 2,
    nickname: 'black',
    rating: 1750,
    points: 4,
  );

  TournamentBoard board({GameSide? turn}) => TournamentBoard(
    gameId: 'g1',
    boardNumber: 1,
    white: white,
    black: black,
    startedAt: lastMove.subtract(const Duration(minutes: 5)),
    isFinished: false,
    whiteTimeMs: 120000,
    blackTimeMs: 90000,
    turn: turn,
    lastMoveAt: lastMove,
  );

  test('the side to move is counted down, the other is not', () {
    final at = lastMove.add(const Duration(seconds: 20));
    final b = board(turn: .white);

    expect(b.remainingFor(GameSide.white, at), const Duration(seconds: 100));
    expect(b.remainingFor(GameSide.black, at), const Duration(seconds: 90));
  });

  test('a stopped clock is nobody counting down', () {
    // An unlimited game, or one that has not seen its second move: the server
    // sends no turn, and neither number should drift.
    final at = lastMove.add(const Duration(minutes: 3));
    final b = board();

    expect(b.remainingFor(GameSide.white, at), const Duration(seconds: 120));
    expect(b.remainingFor(GameSide.black, at), const Duration(seconds: 90));
  });

  test('a clock never runs past zero into a negative', () {
    final at = lastMove.add(const Duration(minutes: 10));

    expect(
      board(turn: .black).remainingFor(GameSide.black, at),
      Duration.zero,
    );
  });

  test('at the moment of the move nothing has been spent yet', () {
    final b = board(turn: .white);

    expect(b.remainingFor(GameSide.white, lastMove), const Duration(seconds: 120));
  });
}
