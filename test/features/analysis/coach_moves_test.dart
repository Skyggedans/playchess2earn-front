import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/domain/coach_moves.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';

MoveAnalysis _move(int ply, String san) =>
    MoveAnalysis(ply: ply, side: ply.isOdd ? .white : .black, san: san);

/// 1. e4 e5 2. Nf3 Nc6 3. Bc4 Nd4 4. Nxe5 Qg5 5. Nxf7 Qxg2 6. Rf1 Qxe4+
/// 7. Be2 Nf3#.
final _game = [
  'e4', 'e5', 'Nf3', 'Nc6', 'Bc4', 'Nd4', 'Nxe5', 'Qg5', 'Nxf7', 'Qxg2', //
  'Rf1', 'Qxe4+', 'Be2', 'Nf3#',
].indexed.map((entry) => _move(entry.$1 + 1, entry.$2)).toList();

List<int?> _links(String text) => coachTextPieces(
  text,
  _game,
).where((piece) => piece.ply != null).map((piece) => piece.ply).toList();

/// The moves the coach names in its answer link to where the game played
/// them, and nothing else does (EG-795).
void main() {
  test('the text is cut into plain stretches and links, and reads back '
      'whole', () {
    const text =
        'After 4. Nxe5 the queen came out with 4... Qg5, and Qxg2 won.';

    final pieces = coachTextPieces(text, _game);

    expect(pieces.map((piece) => piece.text).join(), text);
    expect(pieces, const [
      CoachTextPiece('After '),
      CoachTextPiece('4. Nxe5', ply: 7),
      CoachTextPiece(' the queen came out with '),
      CoachTextPiece('4... Qg5', ply: 8),
      CoachTextPiece(', and '),
      CoachTextPiece('Qxg2', ply: 10),
      CoachTextPiece(' won.'),
    ]);
  });

  test('a numbered move links to its ply — white after a dot, black after '
      'three or an ellipsis', () {
    expect(_links('5. Nxf7'), [9]);
    expect(_links('5... Qxg2'), [10]);
    expect(_links('6…Qxe4+'), [12]);
    expect(_links('7.Be2'), [13]);
  });

  test('the reply written straight after a numbered white move links to '
      'black\'s ply', () {
    expect(_links('the trap 7. Be2 Nf3# ended it'), [13, 14]);
    expect(_links('1. e4 e5 was the opening'), [1, 2]);
  });

  test('check, mate and annotation marks need not match the game\'s', () {
    expect(_links('Qxe4 forked them'), [12]);
    expect(_links('6... Qxe4+! was crushing'), [12]);
    expect(_links('7... Nf3#?! mated'), [14]);
  });

  test('a move the game did not play there stays plain — the coach\'s '
      'suggestion is not the game', () {
    expect(_links('5. d4 was better'), isEmpty);
    expect(_links('4... Qg5 then 5. Qh5'), [8]);
    expect(_links('Kxd7 would lose'), isEmpty);
  });

  test('a bare square is not a link, nor a move the game played twice or '
      'more', () {
    expect(_links('the knight on e5 was strong'), isEmpty);
    expect(_links('Nf3 was played'), isEmpty);
  });

  test('a token inside a word is not a move', () {
    expect(_links('xQg5x, aQxg2'), isEmpty);
  });

  test('with no moves the text is one plain piece', () {
    expect(coachTextPieces('9. Qg4+ wins', const []), const [
      CoachTextPiece('9. Qg4+ wins'),
    ]);
  });
}
