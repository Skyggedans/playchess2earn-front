import 'package:playchess2earn/src/features/game/domain/entities/move.dart';

/// How long the ply at [index] of [history] took: the time between it and the
/// ply before it, as the server stamped them.
///
/// Null for the first ply, which has nothing before it to measure from, and
/// wherever either stamp is missing — a list rebuilt from the board alone
/// knows no times until a frame has named them.
Duration? moveTimeOf(List<Move> history, int index) {
  if (index <= 0 || index >= history.length) return null;

  final playedAt = history[index].playedAtMs;
  final before = history[index - 1].playedAtMs;

  if (playedAt == null || before == null || playedAt < before) return null;

  return Duration(milliseconds: playedAt - before);
}

/// [spent] as it is written beside a move: `0.4s` under a second, `7s` under a
/// minute, `1:05` from there on.
String formatMoveTime(Duration spent) {
  if (spent < const Duration(seconds: 1)) {
    return '${(spent.inMilliseconds / 1000).toStringAsFixed(1)}s';
  }

  if (spent < const Duration(minutes: 1)) return '${spent.inSeconds}s';

  final seconds = (spent.inSeconds % 60).toString().padLeft(2, '0');

  return '${spent.inMinutes}:$seconds';
}

/// The piece a move in standard notation was made with, as its SAN letter
/// (`N` of `Nf3`), or null for a pawn move and for castling.
String? sanPieceLetter(String san) =>
    san.isNotEmpty && 'KQRBN'.contains(san[0]) ? san[0] : null;
