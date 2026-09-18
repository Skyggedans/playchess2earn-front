// One-off generator: turns famous games' SAN move lists into per-ply data
// (uci / san / piece / FEN-after) using dartchess, emitting JSON for the DB
// seeder. Run: `dart run tool/seed_games.dart > /tmp/seed_games.json`.
import 'dart:convert';
import 'dart:io';

import 'package:dartchess/dartchess.dart';

/// A famous game: metadata + the move list in SAN.
class _Game {
  const _Game({
    required this.title,
    required this.white,
    required this.black,
    required this.whiteRating,
    required this.blackRating,
    required this.status,
    required this.winner,
    required this.sans,
  });

  final String title;
  final String white;
  final String black;
  final int whiteRating;
  final int blackRating;
  final String status; // FINISH | RESIGN
  final String? winner; // WHITE | BLACK | null
  final List<String> sans;
}

const _games = <_Game>[
  _Game(
    title: 'Morphy vs Allies — Paris Opera, 1858',
    white: 'Paul Morphy',
    black: 'Opera Allies',
    whiteRating: 2650,
    blackRating: 2300,
    status: 'FINISH',
    winner: 'WHITE',
    sans: [
      'e4',
      'e5',
      'Nf3',
      'd6',
      'd4',
      'Bg4',
      'dxe5',
      'Bxf3',
      'Qxf3',
      'dxe5',
      'Bc4',
      'Nf6',
      'Qb3',
      'Qe7',
      'Nc3',
      'c6',
      'Bg5',
      'b5',
      'Nxb5',
      'cxb5',
      'Bxb5+',
      'Nbd7',
      'O-O-O',
      'Rd8',
      'Rxd7',
      'Rxd7',
      'Rd1',
      'Qe6',
      'Bxd7+',
      'Nxd7',
      'Qb8+',
      'Nxb8',
      'Rd8#',
    ],
  ),
  _Game(
    title: 'Byrne vs Fischer — "Game of the Century", New York 1956',
    white: 'Donald Byrne',
    black: 'Bobby Fischer',
    whiteRating: 2550,
    blackRating: 2580,
    status: 'FINISH',
    winner: 'BLACK',
    sans: [
      'Nf3',
      'Nf6',
      'c4',
      'g6',
      'Nc3',
      'Bg7',
      'd4',
      'O-O',
      'Bf4',
      'd5',
      'Qb3',
      'dxc4',
      'Qxc4',
      'c6',
      'e4',
      'Nbd7',
      'Rd1',
      'Nb6',
      'Qc5',
      'Bg4',
      'Bg5',
      'Na4',
      'Qa3',
      'Nxc3',
      'bxc3',
      'Nxe4',
      'Bxe7',
      'Qb6',
      'Bc4',
      'Nxc3',
      'Bc5',
      'Rfe8+',
      'Kf1',
      'Be6',
      'Bxb6',
      'Bxc4+',
      'Kg1',
      'Ne2+',
      'Kf1',
      'Nxd4+',
      'Kg1',
      'Ne2+',
      'Kf1',
      'Nc3+',
      'Kg1',
      'axb6',
      'Qb4',
      'Ra4',
      'Qxb6',
      'Nxd1',
      'h3',
      'Rxa2',
      'Kh2',
      'Nxf2',
      'Re1',
      'Rxe1',
      'Qd8+',
      'Bf8',
      'Nxe1',
      'Bd5',
      'Nf3',
      'Ne4',
      'Qb8',
      'b5',
      'h4',
      'h5',
      'Ne5',
      'Kg7',
      'Kg1',
      'Bc5+',
      'Kf1',
      'Ng3+',
      'Ke1',
      'Bb4+',
      'Kd1',
      'Bb3+',
      'Kc1',
      'Ne2+',
      'Kb1',
      'Nc3+',
      'Kc1',
      'Rc2#',
    ],
  ),
  _Game(
    title: 'Kasparov vs Topalov — "Kasparov\'s Immortal", Wijk aan Zee 1999',
    white: 'Garry Kasparov',
    black: 'Veselin Topalov',
    whiteRating: 2812,
    blackRating: 2700,
    status: 'RESIGN',
    winner: 'WHITE',
    sans: [
      'e4',
      'd6',
      'd4',
      'Nf6',
      'Nc3',
      'g6',
      'Be3',
      'Bg7',
      'Qd2',
      'c6',
      'f3',
      'b5',
      'Nge2',
      'Nbd7',
      'Bh6',
      'Bxh6',
      'Qxh6',
      'Bb7',
      'a3',
      'e5',
      'O-O-O',
      'Qe7',
      'Kb1',
      'a6',
      'Nc1',
      'O-O-O',
      'Nb3',
      'exd4',
      'Rxd4',
      'c5',
      'Rd1',
      'Nb6',
      'g3',
      'Kb8',
      'Na5',
      'Ba8',
      'Bh3',
      'd5',
      'Qf4+',
      'Ka7',
      'Rhe1',
      'd4',
      'Nd5',
      'Nbxd5',
      'exd5',
      'Qd6',
      'Rxd4',
      'cxd4',
      'Re7+',
      'Kb6',
      'Qxd4+',
      'Kxa5',
      'b4+',
      'Ka4',
      'Qc3',
      'Qxd5',
      'Ra7',
      'Bb7',
      'Rxb7',
      'Qc4',
      'Qxf6',
      'Kxa3',
      'Qxa6+',
      'Kxb4',
      'c3+',
      'Kxc3',
      'Qa1+',
      'Kd2',
      'Qb2+',
      'Kd1',
      'Bf1',
      'Rd2',
      'Rd7',
      'Rxd7',
      'Bxc4',
      'bxc4',
      'Qxh8',
      'Rd3',
      'Qa8',
      'c3',
      'Qa4+',
      'Ke1',
      'f4',
      'f5',
      'Kc1',
      'Rd2',
      'Qa7',
    ],
  ),
];

void main() {
  final out = <Map<String, dynamic>>[];

  for (final game in _games) {
    Position pos = Chess.initial;
    final plies = <Map<String, dynamic>>[];

    for (var i = 0; i < game.sans.length; i++) {
      final san = game.sans[i];
      final move = pos.parseSan(san);

      if (move == null || move is! NormalMove) {
        throw StateError('Bad SAN "$san" at ply ${i + 1} of "${game.title}"');
      }

      final whiteToMove = pos.turn == Side.white;
      final role = pos.board.roleAt(move.from)!;
      final letter = role.uppercaseLetter;
      final uci = move.uci;

      pos = pos.play(move);

      plies.add({
        'n': i + 1,
        'side': whiteToMove ? 'WHITE' : 'BLACK',
        'from': uci.substring(0, 2),
        'to': uci.substring(2, 4),
        'uci': uci,
        'san': san,
        'piece': whiteToMove ? letter : letter.toLowerCase(),
        'fen': pos.fen,
      });
    }

    out.add({
      'title': game.title,
      'white': game.white,
      'black': game.black,
      'whiteRating': game.whiteRating,
      'blackRating': game.blackRating,
      'status': game.status,
      'winner': game.winner,
      'finalFen': pos.fen,
      'plies': plies,
    });
  }

  stdout.writeln(const JsonEncoder.withIndent('  ').convert(out));
}
