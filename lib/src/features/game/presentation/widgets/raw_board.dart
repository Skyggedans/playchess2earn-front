import 'dart:math';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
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
    this._onMove,
  });

  final GameState _gameState;
  final bool _isPreview;

  final void Function(
    String from,
    String to,
    String uci, {
    Piece? promotion,
    bool? isDrop,
  })?
  _onMove;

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

  dc.Side _getOrientation(GameState gameState) => switch (gameState.ownSide) {
    .black => .black,
    .white => .white,
    null => .white,
  };

  dc.Side _getSideToMove(GameState gameState) =>
      switch (gameState.currentSide) {
        .black => .black,
        .white => .white,
        null => .white,
      };

  dc.NormalMove? _getLastMove(GameState gameState) =>
      gameState.lastMove != null &&
          gameState.lastMove!.from != null &&
          gameState.lastMove!.to != null
      ? dc.NormalMove(
          from: dc.Square.fromName(gameState.lastMove!.from!),
          to: dc.Square.fromName(gameState.lastMove!.to!),
        )
      : null;

  cg.ValidMoves _getValidMoves(GameState gameState) => {
    for (final entry in gameState.legalMoves.entries)
      dc.Square.fromName(entry.key): entry.value
          .map(dc.Square.fromName)
          .toSet(),
  };

  /// The king's square when the side to move is in check — chessground draws the
  /// check highlight there. Null when not in check (or the fen is missing).
  dc.Square? _getKingInCheck(GameState gameState, dc.Side sideToMove) {
    if (!gameState.inCheck) return null;

    final fen = gameState.fen;

    if (fen == null) return null;

    // Guard against exotic variant fens the board parser might reject — a
    // missing check highlight is preferable to crashing the board.
    try {
      return dc.Board.parseFen(fen.split(' ').first).kingOf(sideToMove);
    } catch (_) {
      return null;
    }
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
      final board = dc.Board.parseFen(fen.split(' ').first);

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
    final onMove = _onMove;

    if (onMove == null) return;

    final premove = controller.premove;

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
      isDrop: false,
    );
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

    useEffect(() {
      controller.updatePosition(_buildGame(_gameState));
      _tryPlayPremove(controller);

      return null;
    }, [_gameState]);

    return LayoutBuilder(
      builder: (context, constraints) {
        final orientation = _getOrientation(_gameState);
        final size = min(constraints.maxHeight, constraints.maxWidth);

        final innerRadius = BorderRadius.circular(
          boardCornerRadius - boardBorderWidth,
        );

        return Stack(
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Palette.yellow,
                  width: boardBorderWidth,
                ),
                borderRadius: BorderRadius.circular(boardCornerRadius),
              ),
              child: ClipRRect(
                borderRadius: innerRadius,
                child: cg.Chessboard(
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
                  ),
                  onMove: (move, {viaDragAndDrop}) {
                    if (move is! dc.NormalMove) return;

                    final role = move.promotion;

                    _onMove?.call(
                      move.from.name,
                      move.to.name,
                      move.uci,
                      promotion: role == null
                          ? null
                          : _getPromotionPiece(role, _gameState),
                      isDrop: viaDragAndDrop,
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              child: Text(
                _gameState.id ?? '',
                style: context.textTheme.labelSmall,
              ),
            ),
          ],
        );
      },
    );
  }
}
