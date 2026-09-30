import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:bishop/bishop.dart' as bishop;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/features/game/application/chess/board_fen.dart';
import 'package:playchess2earn/src/features/game/application/chess/pockets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// Random games of every variant, played by dartchess and replayed through
/// the real feed frame by frame.
///
/// dartchess stands in for the server: it writes the SAN, the UCI and the FEN
/// the way scalachess does (standard disambiguation, `P@e4` drops, the king's
/// castled square in UCI, a crazyhouse board's hands after its eighth rank),
/// and the client's bishop board must follow. After every frame the board
/// must show the frame's position and hands, hold as many plies as the frame
/// says, and offer a move while the game is live; and none of it may have
/// needed the desync repair to get there.
///
/// Repetition is not a game end here: the server draws on the fifth, bishop
/// on the third, so a game simply stops where the two would part ways.
///
/// `PC2E_REPLAY_GAMES` sets games per variant (default [_defaultGames]); a
/// failure prints the variant, the seed and the moves so far.
const _gameId = 'g1';
const _defaultGames = 20;
const _maxPlies = 80;

final _games =
    int.tryParse(Platform.environment['PC2E_REPLAY_GAMES'] ?? '') ??
    _defaultGames;

const _promotions = [
  dc.Role.queen,
  dc.Role.rook,
  dc.Role.bishop,
  dc.Role.knight,
];

const _dropRoles = [
  dc.Role.pawn,
  dc.Role.knight,
  dc.Role.bishop,
  dc.Role.rook,
  dc.Role.queen,
];

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

class _FakeGameRepository implements GameRepository {
  _FakeGameRepository(this.variant);

  final GameVariant variant;
  final frames = StreamController<GameState>.broadcast();

  @override
  Future<Game> getById(String id) async =>
      Game.defaults().copyWith(id: id, variant: variant);

  @override
  Stream<GameState> watchState() => frames.stream;

  @override
  void requestSnapshot() {}
}

/// One ply as the server would frame it, and the oracle's view of the
/// position after it.
class _Ply {
  const _Ply({
    required this.frame,
    required this.san,
    required this.legalMoves,
    required this.legalDrops,
  });

  final GameState frame;
  final String san;

  /// What the side to move may drop, by role, onto which squares — empty
  /// outside crazyhouse.
  final Map<PieceRole, Set<String>> legalDrops;

  /// What the server would accept next, from square to squares — drops
  /// aside, which the board's map does not hold: a hand is not a square.
  final Map<String, Set<String>> legalMoves;
}

class _RandomGame {
  _RandomGame(this.variant, this.seed);

  final GameVariant variant;
  final int seed;

  late final String startFen;
  late final Map<String, Set<String>> startLegalMoves;
  late final List<_Ply> plies;

  bool get isChess960 => variant == .chess960;

  void play() {
    final random = Random(seed);
    var position = _initial();
    final out = <_Ply>[];

    startFen = _serverFen(position.fen);
    startLegalMoves = _legalMoveMap(position);

    while (out.length < _maxPlies) {
      final moves = _legalMoves(position);

      if (moves.isEmpty) break;

      final move = moves[random.nextInt(moves.length)];
      final (next, san) = position.makeSan(move);
      final number = out.length + 1;
      final outcome = next.outcome;

      out.add(
        _Ply(
          frame: GameState(
            id: _gameId,
            receivedAt: DateTime(2026, 9, 17, 19, 0, number),
            status: switch (outcome) {
              null => number < 2 ? .started : .inProgress,
              dc.Outcome(winner: null) => .drawn,
              dc.Outcome() => .finished,
            },
            currentRoundNumber: 1,
            currentSide: outcome == null ? _sideOf(next.turn) : null,
            winnerSide: switch (outcome?.winner) {
              null => null,
              final winner => _sideOf(winner),
            },
            lastMove: Move(
              number: number,
              from: switch (move) {
                dc.NormalMove(:final from) => from.name,
                dc.DropMove() => null,
              },
              to: move.to.name,
              san: san,
              uci: move.uci,
            ),
            fen: _serverFen(next.fen),
            halfMoves: number,
            fullMoves: next.fullmoves,
          ),
          san: san,
          legalMoves: _legalMoveMap(next),
          legalDrops: _legalDropMap(next),
        ),
      );

      if (outcome != null) break;

      position = next;
    }

    plies = out;
  }

  /// What a SUBSCRIBE gets at the start of the round.
  GameState get start => GameState(
    id: _gameId,
    receivedAt: DateTime(2026, 9, 17, 19, 0),
    status: .started,
    currentRoundNumber: 1,
    currentSide: .white,
    fen: startFen,
    startFen: startFen,
  );

  dc.Position _initial() => switch (variant) {
    .classic => dc.Chess.initial,
    .chess960 => dc.Chess.fromSetup(
      dc.Setup.parseFen(bishop.Chess960StartPosBuilder().build(seed: seed)),
    ),
    .antiChess => dc.Antichess.initial,
    .atomic => dc.Atomic.initial,
    .crazyHouse => dc.Crazyhouse.initial,
    .horde => dc.Horde.initial,
    .kingOfTheHill => dc.KingOfTheHill.initial,
    .racingKings => dc.RacingKings.initial,
    .threeCheck => dc.ThreeCheck.initial,
  };

  /// Every legal move, spelled as the server spells it: a promotion per
  /// piece, castling as the king's two-square move outside Chess960 (where
  /// king-takes-rook is the only form that survives any back rank), a drop
  /// per piece in hand.
  List<dc.Move> _legalMoves(dc.Position position) {
    final moves = <dc.Move>[];

    for (final entry in position.legalMoves.entries) {
      final from = entry.key;
      final piece = position.board.pieceAt(from)!;

      for (final to in entry.value.squares) {
        final isCastling =
            piece.role == .king &&
            position.board.pieceAt(to)?.color == position.turn;

        final isPromotion =
            piece.role == .pawn && (to.rank == .first || to.rank == .eighth);

        if (isCastling && !isChess960) {
          final file = to.file > from.file ? dc.File.g : dc.File.c;

          moves.add(
            dc.NormalMove(
              from: from,
              to: dc.Square.fromCoords(file, from.rank),
            ),
          );
        } else if (isPromotion) {
          moves.addAll(
            _promotions.map(
              (role) => dc.NormalMove(from: from, to: to, promotion: role),
            ),
          );
        } else {
          moves.add(dc.NormalMove(from: from, to: to));
        }
      }
    }

    final pockets = position.pockets;

    if (pockets != null) {
      for (final to in position.legalDrops.squares) {
        for (final role in _dropRoles) {
          final isPawnOnBackRank =
              role == .pawn && (to.rank == .first || to.rank == .eighth);

          if (pockets.of(position.turn, role) > 0 && !isPawnOnBackRank) {
            moves.add(dc.DropMove(to: to, role: role));
          }
        }
      }
    }

    return moves;
  }

  /// The piece moves of [position] as the board's map holds them: by the
  /// squares, castling spelled the way the UCI is.
  Map<String, Set<String>> _legalMoveMap(dc.Position position) {
    final map = <String, Set<String>>{};

    for (final move in _legalMoves(position)) {
      if (move case dc.NormalMove(:final from, :final to)) {
        map.putIfAbsent(from.name, () => {}).add(to.name);
      }
    }

    return map;
  }

  /// The drops of [position], by role, as the board offers them.
  Map<PieceRole, Set<String>> _legalDropMap(dc.Position position) {
    final map = <PieceRole, Set<String>>{};

    for (final move in _legalMoves(position)) {
      if (move case dc.DropMove(:final role, :final to)) {
        map.putIfAbsent(_roleOf(role), () => {}).add(to.name);
      }
    }

    return map;
  }

  PieceRole _roleOf(dc.Role role) => switch (role) {
    .pawn => .pawn,
    .knight => .knight,
    .bishop => .bishop,
    .rook => .rook,
    .queen => .queen,
    .king => .king,
  };

  GameSide _sideOf(dc.Side side) => switch (side) {
    .white => .white,
    .black => .black,
  };

  @override
  String toString() =>
      '${variant.name} seed $seed from $startFen: '
      '${plies.map((p) => p.san).join(' ')}';
}

/// [fen] as scalachess writes it: the hands of a crazyhouse board as a
/// ninth `/` segment, where dartchess writes them in brackets.
String _serverFen(String fen) {
  final fields = fen.split(' ');
  final board = fields.first;

  if (!board.endsWith(']')) return fen;

  final hands = board.substring(board.indexOf('[') + 1, board.length - 1);
  final ranks = board.substring(0, board.indexOf('['));

  return ['$ranks/$hands', ...fields.skip(1)].join(' ');
}

Map<String, Set<String>> _asMap(IMap<String, ISet<String>> moves) =>
    moves.unlock.map((from, tos) => MapEntry(from, tos.unlock));

Map<PieceRole, Set<String>> _asDropMap(IMap<PieceRole, ISet<String>> drops) =>
    drops.unlock.map((role, squares) => MapEntry(role, squares.unlock));

Future<void> _settle() async {
  for (final _ in Iterable<int>.generate(5)) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  for (final variant in GameVariant.values) {
    test(
      '${variant.name}: $_games random games replay through the feed',
      () async {
        for (final seed in Iterable<int>.generate(_games)) {
          final game = _RandomGame(variant, seed)..play();

          await _replay(game);
        }
      },
      // A hundred games of one variant take a couple of minutes.
      timeout: const Timeout(Duration(minutes: 15)),
    );
  }
}

Future<void> _replay(_RandomGame game) async {
  final repository = _FakeGameRepository(game.variant);
  final sink = _RecordingSink();

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => null),
      gameRepositoryProvider(_gameId).overrideWithValue(repository),
      clientErrorSinkProvider.overrideWithValue(sink),
      walletBalanceProvider.overrideWith(
        (ref) async => const WalletBalance(
          availableUsd: 0,
          pendingUsd: 0,
          currency: 'USDT',
        ),
      ),
    ],
  );

  try {
    container.listen(gameStateFeedProvider(_gameId), (_, _) {});
    await _settle();

    GameState? current() {
      final feed = container.read(gameStateFeedProvider(_gameId));

      if (feed.hasError) {
        fail('$game — the feed failed: ${feed.error}\n${feed.stackTrace}');
      }

      return feed.value;
    }

    Future<void> send(GameState frame) async {
      repository.frames.add(frame);
      await _settle();
    }

    await send(game.start);

    expect(
      boardOf(current()!.fen!),
      boardOf(game.startFen),
      reason: '$game — the board at the start of the round',
    );
    expect(
      _asMap(current()!.legalMoves),
      game.startLegalMoves,
      reason: '$game — the moves offered at the start of the round',
    );

    for (final ply in game.plies) {
      final number = ply.frame.lastMove!.number!;
      final where = '$game — after ply $number (${ply.san})';

      // The move frame, then the evaluation frame that repeats the move.
      await send(ply.frame);
      await send(ply.frame);

      final state = current()!;

      expect(boardOf(state.fen!), boardOf(ply.frame.fen!), reason: where);
      expect(
        pocketsOfFen(state.fen!),
        pocketsOfFen(ply.frame.fen!),
        reason: '$where — the hands',
      );
      expect(state.history.length, number, reason: where);

      if (ply.frame.status?.isLive == true) {
        expect(_asMap(state.legalMoves), ply.legalMoves, reason: where);
        expect(
          _asDropMap(state.legalDrops),
          ply.legalDrops,
          reason: '$where — the drops',
        );
      }
    }

    expect(
      sink.reports.where((r) => r.source == 'game:frames'),
      isEmpty,
      reason: '$game — the board needed the desync repair',
    );
  } finally {
    await repository.frames.close();
    container.dispose();
  }
}
