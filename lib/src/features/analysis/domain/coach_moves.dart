import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';

/// A stretch of the coach's text: plain, or a move of the game the board can
/// be taken to — [ply] is where.
@immutable
class CoachTextPiece {
  const CoachTextPiece(this.text, {this.ply});

  final String text;
  final int? ply;

  @override
  bool operator ==(Object other) =>
      other is CoachTextPiece && other.text == text && other.ply == ply;

  @override
  int get hashCode => Object.hash(text, ply);

  @override
  String toString() => ply == null ? '"$text"' : '"$text"@$ply';
}

/// A move written in SAN, optionally after its number (`9.`, `9...`, `9…`):
/// castling, a piece or pawn move with its capture, promotion, check and
/// annotation, or a crazyhouse drop.
final _token = RegExp(
  r'(?<![\w@])'
  r'(?:(\d+)\s*(\.\.\.|…|\.)\s*)?'
  r'('
  r'(?:O-O-O|O-O|0-0-0|0-0)'
  r'|(?:[PNBRQK]?@[a-h][1-8])'
  r'|(?:[NBRQK][a-h]?[1-8]?x?[a-h][1-8])'
  r'|(?:[a-h]x[a-h][1-8](?:=?[NBRQ])?)'
  r'|(?:[a-h][1-8](?:=?[NBRQ])?)'
  r')'
  r'([+#]?[!?]*)'
  r'(?![\w])',
);

final _bareSquare = RegExp(r'^[a-h][1-8]$');

/// [text] cut into its plain stretches and the moves of [moves] it names.
///
/// A move is linked only where it can be told which one it is, and only to
/// the game's own move — the coach also writes the lines it would have played
/// instead, and those must not send the board somewhere they were never
/// played:
///
/// - after its number, to that ply, when the game played that move there —
///   `9. Qg4+` is white's ninth, `9... Kxd7` black's;
/// - straight after a numbered white move (`9. Qg4+ Kxd7`), to black's reply;
/// - on its own, when the game played it exactly once — and never a bare
///   square like `e4`, which is as often where a piece stands as a move.
List<CoachTextPiece> coachTextPieces(String text, List<MoveAnalysis> moves) {
  final sanByPly = {
    for (final move in moves)
      if (move.san case final san?) move.ply: _normalised(san),
  };

  final pieces = <CoachTextPiece>[];
  var cursor = 0;
  int? replyPly;

  // Stepping through the matches with a cursor: each one's link depends on
  // the one before it (a numbered white move makes the next a reply).
  for (final match in _token.allMatches(text)) {
    final number = int.tryParse(match.group(1) ?? '');
    final dots = match.group(2);
    final san = _normalised(match.group(3)!);
    final between = text.substring(cursor, match.start);
    final isReply = replyPly != null && between.trim().isEmpty;

    final ply = number != null
        ? (dots == '.' ? number * 2 - 1 : number * 2)
        : isReply
        ? replyPly
        : _bareSquare.hasMatch(san)
        ? null
        : _onlyPlyOf(san, sanByPly);

    final linked = ply != null && sanByPly[ply] == san ? ply : null;

    replyPly = number != null && dots == '.' && linked != null
        ? linked + 1
        : null;

    if (linked == null) continue;

    if (between.isNotEmpty) pieces.add(CoachTextPiece(between));

    pieces.add(CoachTextPiece(match.group(0)!, ply: linked));
    cursor = match.end;
  }

  if (cursor < text.length) pieces.add(CoachTextPiece(text.substring(cursor)));

  return pieces;
}

int? _onlyPlyOf(String san, Map<int, String> sanByPly) {
  final plies = sanByPly.entries.where((entry) => entry.value == san).toList();

  return plies.length == 1 ? plies.single.key : null;
}

/// SAN as compared: no check, mate or annotation marks, castling with `O`.
String _normalised(String san) =>
    san.replaceAll(RegExp(r'[+#!?]'), '').replaceAll('0', 'O');
