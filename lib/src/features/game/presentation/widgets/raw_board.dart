import 'dart:math';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/piece_role_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/board_moves.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';

/// Outer radius of the board frame. The board is inset by [boardBorderWidth]
/// on every side so it still fits exactly within its allotted square.
const double boardBorderWidth = 2.0;
const double boardCornerRadius = 14.0;

class RawBoard extends HookConsumerWidget {
  const RawBoard({
    super.key,
    required this._gameState,
    this._isPreview = false,
    this._isFlipped = false,
    this._onMove,
    this._onDrop,
    this._dropRole,
    this._onDropRoleUsed,
  });

  final GameState _gameState;
  final bool _isPreview;

  /// Show the board from the other side. Off by default, so every preview call
  /// site keeps the orientation it had.
  final bool _isFlipped;

  final void Function(String from, String to, String uci, {Piece? promotion})?
  _onMove;

  /// A crazyhouse drop: a [PieceRole] from the hand onto the named square.
  final void Function(PieceRole role, String square)? _onDrop;

  /// A piece of the hand chosen by a tap: the next tap on the board drops it
  /// there, or lets the choice go, and [_onDropRoleUsed] says it was used.
  final PieceRole? _dropRole;
  final VoidCallback? _onDropRoleUsed;

  cg.PlayerSide _getPlayerSide(GameState gameState) {
    if (const <GameStatus>[
      .aborted,
      .drawn,
      .finished,
      .forfeited,
      .resigned,
      .timedOut,
      .waitingForOpponent,
    ].contains(gameState.status)) {
      return .none;
    }

    return switch (gameState.ownSide) {
      .black => .black,
      .white => .white,
      null => .none,
    };
  }

  dc.Side _getOrientation(GameState gameState) {
    final dc.Side own = switch (gameState.ownSide) {
      .black => .black,
      .white => .white,
      null => .white,
    };

    return _isFlipped ? own.opposite : own;
  }

  dc.Side _getSideToMove(GameState gameState) =>
      switch (gameState.currentSide) {
        .black => .black,
        .white => .white,
        null => .white,
      };

  dc.Move? _getLastMove(GameState gameState) {
    final lastMove = gameState.lastMove;

    return lastMove == null
        ? null
        : boardMoveOf(from: lastMove.from, to: lastMove.to, uci: lastMove.uci);
  }

  cg.ValidMoves _getValidMoves(GameState gameState) => {
    for (final entry in gameState.legalMoves.entries)
      dc.Square.fromName(entry.key): entry.value
          .map(dc.Square.fromName)
          .toSet(),
  };

  /// Where a piece of the hand may go, whatever the piece: the board keeps a
  /// pawn off the back ranks on its own, and no other rule depends on it.
  cg.ValidDropSquares _getValidDropSquares(GameState gameState) => {
    for (final squares in gameState.legalDrops.values)
      ...squares.map(dc.Square.fromName),
  };

  bool _isCrazyhouse(GameState gameState) =>
      gameState.lobbyGame?.variant == .crazyHouse;

  /// The king's square when the side to move is in check — chessground draws the
  /// check highlight there. Null when not in check (or the fen is missing).
  dc.Square? _getKingInCheck(GameState gameState, dc.Side sideToMove) {
    if (!gameState.inCheck) return null;

    final fen = gameState.fen;

    return fen == null ? null : checkedKingOf(fen, sideToMove);
  }

  Piece? _getPromotionPiece(dc.Role role, GameState gameState) =>
      gameState.ownSide == .black
      ? switch (role) {
          .knight => .blackKnight,
          .queen => .blackQueen,
          .rook => .blackRook,
          .bishop => .blackBishop,
          _ => null,
        }
      : switch (role) {
          .knight => .whiteKnight,
          .queen => .whiteQueen,
          .rook => .whiteRook,
          .bishop => .whiteBishop,
          _ => null,
        };

  /// A pure chessground position snapshot for [gameState]. Callbacks live on the
  /// [cg.Chessboard] widget / controller, not here (chessground 10.x).
  cg.GameData _buildGame(GameState gameState) {
    final sideToMove = _getSideToMove(gameState);

    return cg.GameData(
      fen: gameState.fen!,
      playerSide: _getPlayerSide(gameState),
      sideToMove: sideToMove,
      validMoves: _getValidMoves(gameState),
      validDropSquares: _getValidDropSquares(gameState),
      lastMove: _getLastMove(gameState),
      kingSquareInCheck: _getKingInCheck(gameState, sideToMove),
    );
  }

  /// Whether [move] is a pawn reaching the last rank in the current position —
  /// a promotion premove that still needs a piece chosen.
  bool _isPromotionPremove(dc.NormalMove move) {
    final fen = _gameState.fen;

    if (fen == null) return false;

    // Guard against a fen the parser rejects — better to send no premove than
    // to crash the board.
    try {
      final board = dc.Setup.parseFen(fen).board;

      final rank = move.to.rank;

      return board.roleAt(move.from) == .pawn &&
          (rank == dc.Rank.first || rank == dc.Rank.eighth);
    } catch (_) {
      return false;
    }
  }

  /// Executes a pending premove once the opponent's move makes it our turn.
  ///
  /// chessground registers the premove on the controller but leaves execution
  /// to the parent (chessground 10.x). We validate it against the fresh legal
  /// moves, discard it if it is no longer playable, and otherwise route it
  /// through [_onMove] — the same path a normal move takes. A promotion premove
  /// left unresolved (auto-queen off) reopens the promotion picker instead.
  void _tryPlayPremove(cg.ChessboardController controller) {
    final premove = controller.premove;

    if (premove is dc.DropMove) {
      _tryPlayDropPremove(controller, premove);

      return;
    }

    final onMove = _onMove;

    if (onMove == null) return;

    if (premove is! dc.NormalMove) return;

    // The premove fires only once it is our turn; an interim update (e.g. a
    // spectator-count change) must leave it pending.
    if (_gameState.currentSide != _gameState.ownSide) return;

    controller.premove = null;

    final legalTargets = _getValidMoves(_gameState)[premove.from];

    if (legalTargets == null || !legalTargets.contains(premove.to)) return;

    if (premove.promotion == null && _isPromotionPremove(premove)) {
      controller.pendingPromotion = premove;

      return;
    }

    final role = premove.promotion;

    onMove(
      premove.from.name,
      premove.to.name,
      premove.uci,
      promotion: role == null ? null : _getPromotionPiece(role, _gameState),
    );
  }

  /// A piece dropped from the hand out of turn, played once the turn comes
  /// if the position still takes it there — the same path as a drop in turn.
  void _tryPlayDropPremove(
    cg.ChessboardController controller,
    dc.DropMove premove,
  ) {
    final onDrop = _onDrop;

    if (onDrop == null) return;

    if (_gameState.currentSide != _gameState.ownSide) return;

    controller.premove = null;

    final role = premove.role.pieceRole;
    final square = premove.to.name;

    if (_gameState.legalDrops[role]?.contains(square) ?? false) {
      onDrop(role, square);
    }
  }

  /// The tap after a piece of the hand was chosen: a drop in turn, where the
  /// position takes it; out of turn a premove, where the board would take one.
  /// Any tap spends the choice.
  void _dropOnTap(
    cg.ChessboardController controller,
    PieceRole role,
    String square, {
    required bool isPremoveEnabled,
  }) {
    _onDropRoleUsed?.call();

    final onDrop = _onDrop;

    if (onDrop == null) return;

    if (_gameState.currentSide == _gameState.ownSide) {
      if (_gameState.legalDrops[role]?.contains(square) ?? false) {
        onDrop(role, square);
      }

      return;
    }

    final target = dc.Square.fromName(square);
    final isBackRankPawn =
        role == .pawn &&
        (target.rank == dc.Rank.first || target.rank == dc.Rank.eighth);

    if (isPremoveEnabled &&
        controller.pieces[target] == null &&
        !isBackRankPawn) {
      controller.premove = dc.DropMove(to: target, role: role.boardRole);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(boardAppearanceProvider);
    final prefs = ref.watch(boardPreferencesProvider);

    // The caller owns the controller: create it once, keep its position in sync
    // with [_gameState], and dispose it when this board leaves the tree.
    final controller = useMemoized(
      () => cg.ChessboardController(game: _buildGame(_gameState)),
      const [],
    );

    useEffect(() => controller.dispose, const []);

    final round = useRef(_gameState.currentRoundNumber);

    useEffect(() {
      // A premove belongs to the round it was made in: the next one starts on
      // a fresh board, very likely seated the other way round (EG-501).
      final isNewRound = _gameState.currentRoundNumber != round.value;

      round.value = _gameState.currentRoundNumber;
      controller.updatePosition(
        _buildGame(_gameState),
        resetPremove: isNewRound,
      );
      _tryPlayPremove(controller);

      return null;
    }, [_gameState]);

    return LayoutBuilder(
      builder: (context, constraints) {
        final orientation = _getOrientation(_gameState);
        final size = min(constraints.maxHeight, constraints.maxWidth);
        final dropRole = _dropRole;
        final ownSide = _gameState.ownSide;

        // A choice the hand no longer backs — the piece went by a drag — is
        // no choice at all.
        final isHoldingDropRole =
            dropRole != null &&
            ownSide != null &&
            (_gameState.pockets[dropRole.pieceFor(
                      ownSide == .black ? .black : .white,
                    )] ??
                    0) >
                0;

        final innerRadius = BorderRadius.circular(
          boardCornerRadius - boardBorderWidth,
        );

        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            border: Border.all(color: Palette.yellow, width: boardBorderWidth),
            borderRadius: BorderRadius.circular(boardCornerRadius),
          ),
          child: ClipRRect(
            borderRadius: innerRadius,
            child: Stack(
              children: [
                cg.Chessboard(
                  size: size - boardBorderWidth * 2,
                  controller: controller,
                  orientation: orientation,
                  settings: cg.ChessboardSettings(
                    enableCoordinates: !_isPreview,
                    borderRadius: innerRadius,
                    pieceAssets: appearance.pieceAssets,
                    colorScheme: appearance.colorScheme,
                    enablePremoves: prefs.premove,
                    autoQueenPromotion: prefs.autoQueen,
                    autoQueenPromotionOnPremove: prefs.autoQueen,
                    enableDrops: _isCrazyhouse(_gameState),
                  ),
                  onMove: (move, {viaDragAndDrop}) {
                    switch (move) {
                      case dc.DropMove(:final role, :final to):
                        _onDrop?.call(role.pieceRole, to.name);
                      case dc.NormalMove(:final promotion):
                        _onMove?.call(
                          move.from.name,
                          move.to.name,
                          move.uci,
                          promotion: promotion == null
                              ? null
                              : _getPromotionPiece(promotion, _gameState),
                        );
                    }
                  },
                ),
                if (isHoldingDropRole)
                  Positioned.fill(
                    child: _DropTapLayer(
                      orientation: orientation,
                      // The position's drops are the side to move's: out
                      // of turn they are the opponent's, and a premove goes
                      // wherever the board would take one.
                      squares: _gameState.currentSide == _gameState.ownSide
                          ? _gameState.legalDrops[dropRole] ??
                                const ISetConst({})
                          : const ISetConst({}),
                      dotColor: appearance.colorScheme.validMoves,
                      onTap: (square) => _dropOnTap(
                        controller,
                        dropRole,
                        square,
                        isPremoveEnabled: prefs.premove,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The square of [side]'s king in [fen] — the check highlight's square. The
/// FEN is read whole, so a crazyhouse board's hands — in brackets, or after
/// the eighth rank — do not hide the king; a FEN nothing can read, any
/// variant's, gives no highlight rather than a broken board.
dc.Square? checkedKingOf(String fen, dc.Side side) {
  try {
    return dc.Setup.parseFen(fen).board.kingOf(side);
  } catch (_) {
    return null;
  }
}

/// While a piece of the hand is chosen, the board takes the next tap for it:
/// dots on the squares it may go to, and any tap — on one of them or not —
/// spends the choice. Squares are named from the board's orientation.
class _DropTapLayer extends StatelessWidget {
  const _DropTapLayer({
    required this.orientation,
    required this.squares,
    required this.dotColor,
    required this.onTap,
  });

  final dc.Side orientation;
  final ISet<String> squares;
  final Color dotColor;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final squareSize = constraints.maxWidth / 8;

        return GestureDetector(
          behavior: .opaque,
          onTapUp: (details) =>
              onTap(_squareAt(details.localPosition, squareSize)),
          child: Stack(
            children: [
              for (final square in squares)
                Positioned.fromRect(
                  key: ValueKey('drop-dot:$square'),
                  rect: _offsetOf(square, squareSize) & Size.square(squareSize),
                  child: Center(
                    child: Container(
                      width: squareSize * 0.3,
                      height: squareSize * 0.3,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: .circle,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _squareAt(Offset position, double squareSize) {
    final column = (position.dx / squareSize).floor().clamp(0, 7);
    final row = (position.dy / squareSize).floor().clamp(0, 7);
    final file = orientation == .white ? column : 7 - column;
    final rank = orientation == .white ? 7 - row : row;

    return '${String.fromCharCode(0x61 + file)}${rank + 1}';
  }

  Offset _offsetOf(String square, double squareSize) {
    final file = square.codeUnitAt(0) - 0x61;
    final rank = int.parse(square.substring(1)) - 1;
    final column = orientation == .white ? file : 7 - file;
    final row = orientation == .white ? 7 - rank : rank;

    return Offset(column * squareSize, row * squareSize);
  }
}
